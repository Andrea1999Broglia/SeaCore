"""Barra di avanzamento delle simulazioni in corso (eseguibili omc in build/ e nelle sue sottocartelle, es. gli
studi di scripts/prestazioni.py in build/prestazioni*/).

Uso: python3 scripts/progresso.py [--ogni S] [--una-volta]

Per ogni eseguibile build/<Modello> in esecuzione legge il tempo simulato dall'ultima riga completa del CSV
(solo la coda del file, con seek) e lo stopTime da <Modello>_init.xml nella cartella dell'eseguibile. La velocità (s simulati per s reali) è
media su una finestra di 10 min (0 se il tempo simulato è fermo); alla prima lettura è la media dall'avvio del
processo. Con --una-volta legge due volte a --campione secondi di distanza (default 60) e mostra la velocità attuale. Costo: qualche lettura di
pochi kB ogni S secondi, trascurabile rispetto alle simulazioni.
"""
import argparse
import os
import re
import shutil
import sys
import time
from collections import deque
from pathlib import Path

BUILD = Path(__file__).resolve().parent.parent / "build"
FINESTRA = 600.0  # s reali su cui si media la velocità


def processi():
    """{etichetta: (secondi dall'avvio, CSV dei risultati, modello)} degli eseguibili di build/ in esecuzione (da /proc,
    senza lanciare ps). Il CSV è quello dell'opzione -r= (relativo alla cartella del processo), altrimenti
    build/<Modello>_res.csv; più esecuzioni dello stesso modello (es. sensibilità con -override) sono righe distinte,
    etichettate con il nome del loro CSV."""
    hz = os.sysconf("SC_CLK_TCK")
    uptime = float(Path("/proc/uptime").read_text().split()[0])
    trovati = {}
    for d in Path("/proc").iterdir():
        if not d.name.isdigit():
            continue
        try:
            exe = os.readlink(d / "exe")
            stat = (d / "stat").read_text()
            argv = (d / "cmdline").read_bytes().decode(errors="replace").split("\0")
            cwd = Path(os.readlink(d / "cwd"))
        except OSError:
            continue
        p = Path(exe)
        if p.is_relative_to(BUILD) and p.name.startswith(("SeaCore.", "SeaCoreTP.")):
            avvio = int(stat.rsplit(")", 1)[1].split()[19]) / hz
            r = next((x[3:] for x in argv if x.startswith("-r=")), None)
            csv = cwd / r if r else p.parent / f"{p.name}_res.csv"
            nome = p.name.removeprefix("SeaCore.")
            if p.parent != BUILD:  # studio in una sottocartella (es. build/prestazioni_portacontainer_ipwr/)
                nome = f"{p.parent.name}/{nome}"
            etichetta = f"{nome} [{csv.name.removesuffix('_res.csv')}]" if r else nome
            trovati[etichetta] = (uptime - avvio, csv, p)
    return trovati


def tempo_simulato(csv: Path) -> float | None:
    """Primo campo dell'ultima riga completa del CSV (legge solo la coda)."""
    try:
        with csv.open("rb") as f:
            f.seek(0, os.SEEK_END)
            fine = f.tell()
            blocco = 4096
            while True:
                inizio = max(0, fine - blocco)
                f.seek(inizio)
                coda = f.read(fine - inizio)
                righe = coda.split(b"\n")
                # l'ultima parte può essere una riga incompleta; serve una riga intera prima di essa
                complete = righe[:-1] if not coda.endswith(b"\n") else righe
                complete = [r for r in complete if r.strip()]
                if len(complete) >= 2 or inizio == 0:
                    riga = complete[-1] if complete else b""
                    break
                blocco *= 4
        return float(riga.split(b",", 1)[0])
    except (OSError, ValueError, IndexError):
        return None


_STOP: dict[str, tuple[float, float]] = {}


def stop_time(exe: Path) -> float | None:
    """stopTime dall'intestazione di <modello>_init.xml nella cartella dell'eseguibile exe, riletto quando il file cambia (un run corto con
    stopTime ridotto e poi il run completo dello stesso modello hanno stopTime diversi: con la cache per nome il run
    completo appariva oltre il 100 %)."""
    percorso = exe.parent / f"{exe.name}_init.xml"
    modello = str(exe)
    try:
        mtime = percorso.stat().st_mtime
        if modello not in _STOP or _STOP[modello][0] != mtime:
            with percorso.open("rb") as f:
                testo = f.read(8192).decode(errors="replace")
            _STOP[modello] = (mtime, float(re.search(r'stopTime\s*=\s*"([^"]+)"', testo).group(1)))
    except (OSError, AttributeError, ValueError):
        return None
    return _STOP[modello][1]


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
    a = ap.parse_args()
    storia: dict[str, deque] = {}
    if a.una_volta:
        # prima lettura, poi attesa: la velocità mostrata è quella degli ultimi a.campione secondi
        t_prima = time.monotonic()
        for m, (_, csv, _) in processi().items():
            t = tempo_simulato(csv)
            if t is not None:
                storia[m] = deque([(t_prima, t)])
        time.sleep(a.campione)
    righe_prec = 0
    while True:
        adesso = time.monotonic()
        larghezza = shutil.get_terminal_size((120, 20)).columns
        proc = processi()
        w = max((len(m) for m in proc), default=0)
        out = [time.strftime("%H:%M:%S") + f"  simulazioni in corso: {len(proc)}"]
        for m in sorted(proc):
            sec, csv, modello = proc[m]
            t, tf = tempo_simulato(csv), stop_time(modello)
            if t is None or not tf:
                out.append(f"{m:<{w}}  (inizializzazione)")
                continue
            h = storia.setdefault(m, deque())
            h.append((adesso, t))
            while len(h) > 2 and adesso - h[0][0] > FINESTRA:
                h.popleft()
            (t0r, t0s) = h[0]
            if adesso - t0r > 30 or (a.una_volta and adesso - t0r > 0):
                # anche se il tempo simulato è fermo: 0x, non la media dall'avvio (che nasconde i blocchi)
                vel = max(0.0, t - t0s) / (adesso - t0r)
            else:
                vel = t / sec if sec > 0 else 0.0
            eta = time.strftime("%H:%M", time.localtime(time.time() + (tf - t) / vel)) + \
                f" (tra {durata((tf - t) / vel)})" if vel > 0 else "?"
            out.append(riga(f"{m:<{w}}", t, tf, vel, eta, larghezza))
        for m in list(storia):
            if m not in proc:
                del storia[m]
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


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(0)
