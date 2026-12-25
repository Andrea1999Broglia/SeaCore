"""Barra di avanzamento delle simulazioni Dymola in corso, come scripts/progresso.py per omc.

Uso: python3 scripts/progresso_dymola.py [--ogni S] [--una-volta] [--campione S] [--cartella DIR ...]

Dymola gira su Windows: i suoi processi non sono in /proc. Si guardano le cartelle di lavoro (default quelle di
scripts/test_dymola.py, C:/Users/andre/SeaCore_dymola/risultati/<modello>/, e la cartella stessa; altre con --cartella,
percorsi WSL /mnt/c/...):
- una simulazione è in corso se nella cartella c'è dsin.txt (scritto da Dymola prima di lanciare dymosim), non c'è
  ancora dsfinal.txt (scritto a fine simulazione) né log.txt (savelog di test_dymola.py, a fine script), c'è un file
  .mat e dymosim.exe è in esecuzione (tasklist.exe); in traduzione se c'è solo script.mos e Dymola.exe è attivo;
- il tempo simulato è il primo valore dell'ultimo punto completo di data_2 nel .mat (formato MAT v4 trasposto,
  binTrans: un punto temporale dopo l'altro, il tempo per primo), calcolato dalla dimensione del file senza leggerlo:
  durante la simulazione l'intestazione di data_2 non è ancora aggiornata;
- lo stopTime è quello di dsin.txt (riga "# StopTime").
La velocità (s simulati per s reali) è media su una finestra di 10 min, alla prima lettura dalla scrittura di dsin.txt;
con --una-volta due letture a --campione secondi di distanza (default 60).
"""
import argparse
import re
import shutil
import struct
import subprocess
import sys
import time
from collections import deque
from pathlib import Path

CARTELLE = [Path("/mnt/c/Users/andre/SeaCore_dymola/risultati")]
FINESTRA = 600.0  # s reali su cui si media la velocità
DIMENSIONE = {0: 8, 1: 4, 2: 4, 3: 2, 4: 2, 5: 1}  # cifra P del tipo MAT v4 -> byte per elemento


def attivi(immagine: str) -> int:
    """Numero di processi Windows con quel nome (tasklist.exe; 0 se non disponibile)."""
    try:
        r = subprocess.run(["tasklist.exe", "/FI", f"IMAGENAME eq {immagine}", "/FO", "CSV", "/NH"],
                           capture_output=True, timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        return 0
    return r.stdout.decode(errors="replace").lower().count(immagine.lower())


def tempo_simulato(mat: Path) -> float | None:
    """Tempo dell'ultimo punto completo di data_2 (MAT v4 di Dymola, binTrans)."""
    try:
        dim_file = mat.stat().st_size
        with mat.open("rb") as f:
            pos = 0
            while True:
                f.seek(pos)
                h = f.read(20)
                if len(h) < 20:
                    return None
                tipo, righe, colonne, imag, lnome = struct.unpack("<5i", h)
                nome = f.read(lnome).rstrip(b"\0").decode(errors="replace")
                elem = DIMENSIONE[(tipo // 10) % 10]
                inizio = pos + 20 + lnome
                if nome == "data_2":
                    punti = (dim_file - inizio) // (righe * elem)
                    if punti < 1:
                        return None
                    f.seek(inizio + (punti - 1) * righe * elem)
                    return struct.unpack("<f" if elem == 4 else "<d", f.read(elem))[0]
                pos = inizio + righe * colonne * elem * (2 if imag else 1)
    except (OSError, struct.error, KeyError, ZeroDivisionError):
        return None


def stop_time(dsin: Path) -> float | None:
    try:
        m = re.search(r"^\s*([-+0-9.eE]+)\s+#\s*StopTime", dsin.read_text(errors="replace"), re.M)
        return float(m.group(1)) if m else None
    except OSError:
        return None


def simulazioni(cartelle, n_dymosim, n_dymola):
    """{etichetta: (stato, secondi dall'avvio, .mat, dsin.txt)}, stato 'simula' o 'traduce'."""
    out = {}
    if not n_dymosim and not n_dymola:
        return out
    for base in cartelle:
        if not base.is_dir():
            continue
        try:
            cartelle_modello = sorted(p for p in base.iterdir() if p.is_dir())
        except OSError:
            continue
        for d in [base] + cartelle_modello:
            # test_dymola.py removes and recreates the folder of each model and Dymola rewrites dsin.txt and the .mat:
            # a file can disappear between exists() and stat(), the folder is then skipped until the next update
            try:
                stato = cartella_in_corso(d, n_dymosim, n_dymola)
            except OSError:
                continue
            if stato:
                out[d.name if d != base else f"{base.name}/"] = stato
    return out


def cartella_in_corso(d, n_dymosim, n_dymola):
    """(stato, secondi dall'avvio, .mat, dsin.txt) for a working folder with a run in progress, else None."""
    dsin, fine = d / "dsin.txt", d / "dsfinal.txt"
    if (d / "log.txt").exists() or (fine.exists() and dsin.exists() and fine.stat().st_mtime >= dsin.stat().st_mtime):
        return None
    mats = sorted(((p.stat().st_mtime, p) for p in d.glob("*.mat")), key=lambda x: x[0])
    if n_dymosim and dsin.exists() and mats:
        return "simula", time.time() - dsin.stat().st_mtime, mats[-1][1], dsin
    if n_dymola and (d / "script.mos").exists() and not dsin.exists():
        return "traduce", time.time() - (d / "script.mos").stat().st_mtime, None, None
    return None


def durata(s: float) -> str:
    s = int(s)
    return f"{s // 3600}h{s % 3600 // 60:02d}m" if s >= 3600 else f"{s // 60}m{s % 60:02d}s"


def riga(nome, t, tf, vel, eta, larghezza):
    frazione = min(max(t / tf, 0.0), 1.0)
    info = f" {100 * frazione:5.1f}% {t:7.0f}/{tf:.0f} s  {vel:5.3f}x  fine {eta}"
    n = max(10, larghezza - len(nome) - len(info) - 4)
    piene = int(frazione * n)
    return f"{nome} [{'#' * piene}{'.' * (n - piene)}]{info}"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--ogni", type=float, default=10.0, help="secondi tra due aggiornamenti")
    ap.add_argument("--una-volta", action="store_true", help="stampa una volta ed esce")
    ap.add_argument("--campione", type=float, default=60.0,
                    help="con --una-volta: secondi tra le due letture da cui si stima la velocità attuale")
    ap.add_argument("--cartella", type=Path, action="append", default=[],
                    help="altre cartelle di lavoro di Dymola (percorso WSL, es. /mnt/c/Users/...)")
    a = ap.parse_args()
    cartelle = CARTELLE + a.cartella
    storia: dict[str, deque] = {}
    if a.una_volta:
        t_prima = time.monotonic()
        for m, (stato, _, mat, _) in simulazioni(cartelle, attivi("dymosim.exe"), attivi("Dymola.exe")).items():
            t = tempo_simulato(mat) if stato == "simula" else None
            if t is not None:
                storia[m] = deque([(t_prima, t)])
        time.sleep(a.campione)
    righe_prec = 0
    while True:
        try:
            out = aggiornamento(cartelle, storia, a.una_volta)
        except Exception as e:  # a transient failure (WSL interop, a file being rewritten) must not stop the monitor
            if a.una_volta:
                raise
            out = [time.strftime("%H:%M:%S") + f"  aggiornamento non riuscito ({type(e).__name__}: {e}), riprovo"]
        if a.una_volta:
            print("\n".join(out))
            return 0
        if righe_prec:
            sys.stdout.write(f"\x1b[{righe_prec}F\x1b[J")
        sys.stdout.write("\n".join(out) + "\n")
        sys.stdout.flush()
        righe_prec = len(out)
        try:
            time.sleep(a.ogni)
        except KeyboardInterrupt:
            return 0


def aggiornamento(cartelle, storia, una_volta):
    """Lines of one update; storia keeps the (time, simulated time) samples of each run for the speed."""
    adesso = time.monotonic()
    larghezza = shutil.get_terminal_size((120, 20)).columns
    n_sim, n_dym = attivi("dymosim.exe"), attivi("Dymola.exe")
    sim = simulazioni(cartelle, n_sim, n_dym)
    w = max((len(m) for m in sim), default=0)
    out = [time.strftime("%H:%M:%S") + f"  Dymola attivi: {n_dym}, simulazioni (dymosim) in corso: {n_sim}"]
    for m in sorted(sim):
        stato, sec, mat, dsin = sim[m]
        if stato == "traduce":
            out.append(f"{m:<{w}}  (traduzione e compilazione, da {durata(sec)})")
            continue
        t, tf = tempo_simulato(mat), stop_time(dsin)
        if t is None or not tf:
            out.append(f"{m:<{w}}  (inizializzazione)")
            continue
        h = storia.setdefault(m, deque())
        h.append((adesso, t))
        while len(h) > 2 and adesso - h[0][0] > FINESTRA:
            h.popleft()
        (t0r, t0s) = h[0]
        if adesso - t0r > 30 or (una_volta and adesso - t0r > 0):
            vel = max(0.0, t - t0s) / (adesso - t0r)
        else:
            vel = t / sec if sec > 0 else 0.0
        resto = (tf - t) / vel if vel > 0 else float("inf")
        eta = (time.strftime("%H:%M", time.localtime(time.time() + resto)) + f" (tra {durata(resto)})"
               if resto < 365*86400 else "?")
        out.append(riga(f"{m:<{w}}", t, tf, vel, eta, larghezza))
    for m in list(storia):
        if m not in sim:
            del storia[m]
    return out


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(0)
