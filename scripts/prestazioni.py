#!/usr/bin/env python3
"""Prestazioni della nave completa: tempo di simulazione per solutore e tolleranza, e scarto dal riferimento.

Compila una sola volta il modello (di default MODELLO_DEFAULT, lo scenario Scram: eventi ed emergenza) nella cartella
dello studio (build/prestazioni*/) e lancia in parallelo l'eseguibile con:
- dassl (default di OpenModelica), ida (solutore lineare denso) e gbode (default: implicito), con jacobiana numerica
  colorata;
- tolleranze 1e-4, 1e-5, 1e-6 (quella degli esempi) e 1e-7;
- riferimento: dassl con tolleranza 1e-8.
Per ogni caso riporta il tempo di calcolo, i passi, le valutazioni della jacobiana e lo scarto dal riferimento sulle
grandezze principali (potenza termica, T media, pressione del primario, livelli dei GV, frequenza, velocità),
normalizzato con l'escursione della grandezza nel riferimento: il massimo e la media nel tempo, per la grandezza peggiore.
Il massimo cade quasi sempre sui fronti (la frequenza allo scatto delle turbine), dove conta lo sfasamento dell'evento
più che l'accuratezza: per confrontare le tolleranze serve lo scarto medio.

Nota: la jacobiana simbolica (--generateDynamicJacobian=symbolic) non si genera con omc 1.27 per le funzioni IF97
(errore nel modulo symbolicJacobian), quindi non è tra i casi.

Nave iPWR (modello *IPWR, studio C-07): stessi casi, cartella build/prestazioni_ipwr/; al posto dei livelli dei GV
(che non ci sono) pressione del vapore e surriscaldamento dei moduli once-through. Dopo l'isolamento del modulo
(scram) la pressione del vapore non è fisica (L-01), ma resta deterministica: lo scarto misura comunque
l'accuratezza numerica.

Portacontainer (modelli Plant.Examples.ContainerShip.*): cartelle build/prestazioni_portacontainer/ (2 anelli)
e build/prestazioni_portacontainer_ipwr/; lo Scram della portacontainer simula 3000 s (A-NUM-17), scram sempre a 1500 s.

Se il riferimento non arriva in fondo (nave iPWR: dassl 1e-8 a circa 0,02 volte il tempo reale) gli scarti si
calcolano sulla finestra comune (colonna finestra_s) e, per i casi completi, anche sull'intero scenario contro il caso
completo più preciso; la tabella si scrive comunque. --ricostruisci rifà la tabella da un CSV dei tempi se lo studio
si è interrotto prima di scriverla.

Uso: python3 scripts/prestazioni.py [--modello Nome] [--paralleli N] [--timeout s] [--timeout-rif s] [--riusa]
                                    [--ricostruisci TEMPI.csv]
"""
import argparse
import os
import re
import signal
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import pandas as pd

from sim import ROOT

VARIABILI_PWR = ["impianto.P_termica", "impianto.T_media.y", "impianto.primario.p_prz", "impianto.gv[1].livello",
                 "impianto.gv[2].livello", "impianto.f", "impianto.v_nodi"]
VARIABILI_IPWR = ["impianto.P_termica", "impianto.T_media.y", "impianto.primario.p_prz", "impianto.gv[1].p_vapore",
                  "impianto.gv[2].p_vapore", "impianto.gv[1].surriscaldamento", "impianto.gv[2].surriscaldamento",
                  "impianto.f", "impianto.v_nodi"]
VARIABILI = VARIABILI_PWR  # scelte in main() secondo il modello
# solutore -> opzioni dell'eseguibile. ida con KLU (il suo default) resta bloccato a t < 0,03 s su questo modello,
# quindi si usa il solutore lineare denso.
SOLUTORI = {"dassl": ["-s=dassl"], "ida": ["-s=ida", "-idaLS=dense"], "gbode": ["-s=gbode"]}
CASI = [(s, tol) for s in SOLUTORI for tol in (1e-4, 1e-5, 1e-6, 1e-7)]
RIF = ("dassl", 1e-8)
T_REGIME = 1200.0  # [s] finestra di regime per gli scarti quando il riferimento è incompleto (scram a 1500 s)


def compila(modello: str, cartella) -> float:
    cartella.mkdir(parents=True, exist_ok=True)
    mos = cartella / "build.mos"
    (cartella / modello).unlink(missing_ok=True)  # altrimenti un eseguibile vecchio maschera una compilazione fallita
    # solo le variabili confrontate: con tutte le variabili ogni CSV pesa circa 470 MB
    filtro = "|".join(re.escape(v) for v in VARIABILI).replace("\\", "\\\\")
    mos.write_text(f'loadModel(Modelica, {{"4.0.0"}});\nloadFile("{ROOT / "src" / "SeaCore" / "package.mo"}");\n'
                   f'buildModel({modello}, outputFormat="csv", variableFilter="{filtro}");\ngetErrorString();\n')
    t0 = time.time()
    r = subprocess.run(["omc", "build.mos"], cwd=cartella, capture_output=True, text=True)
    if not (cartella / modello).exists():
        print(r.stdout[-3000:])
        sys.exit("FAIL: compilazione non riuscita")
    return time.time() - t0


def lancia(modello: str, cartella, solutore: str, tol: float, timeout: float, suffisso: str = "") -> dict:
    """Esegue un caso. tempo_s è il tempo a orologio (include la contesa e un'eventuale sospensione della macchina);
    cpu_s è il tempo di CPU del processo (utente + sistema, da /usr/bin/time), che non conta la sospensione."""
    nome = f"{solutore}_{tol:.0e}{suffisso}"
    t0 = time.time()
    # -tolerance e non -override=tolerance=...: omc 1.27 ignora l'override (solo un warning)
    cmd = ["/usr/bin/time", "-f", "CPU_TEMPO %U %S", f"./{modello}", *SOLUTORI[solutore], f"-tolerance={tol}",
           f"-r={nome}.csv", "-lv=LOG_STATS"]
    # sessione propria: al timeout si ferma tutto il gruppo (time e simulazione), non solo /usr/bin/time
    proc = subprocess.Popen(cmd, cwd=cartella, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
                            start_new_session=True)
    try:
        uscita, errori = proc.communicate(timeout=timeout)
        ok = proc.returncode == 0 and "finished successfully" in uscita
    except subprocess.TimeoutExpired:
        os.killpg(proc.pid, signal.SIGKILL)
        uscita, errori = proc.communicate()
        ok = False
    m = re.search(r"CPU_TEMPO ([\d.]+) ([\d.]+)", errori or "")
    riga = {"solutore": solutore, "tolleranza": tol, "tempo_s": time.time() - t0,
            "cpu_s": float(m.group(1)) + float(m.group(2)) if m else np.nan, "file": cartella / f"{nome}.csv", "ok": ok}
    for chiave, schema in [("passi", r"(\d+) steps taken"), ("jacobiane", r"(\d+) evaluations of jacobian"),
                           ("eventi", r"(\d+) state events"), ("t_jacobiana_s", r"([\d.]+)s time of jacobian")]:
        m = re.search(schema, uscita)
        riga[chiave] = float(m.group(1)) if m else np.nan
    return riga


def leggi(file) -> pd.DataFrame:
    df = pd.read_csv(file, usecols=lambda c: c.strip('"') in set(VARIABILI) | {"time"})
    df.columns = [c.strip('"') for c in df.columns]
    with open(file, "rb") as f:  # caso interrotto: l'ultima riga può essere troncata a metà di un numero
        f.seek(-1, os.SEEK_END)
        if f.read(1) != b"\n":
            df = df.iloc[:-1]
    return df.dropna().drop_duplicates("time", keep="last")


MODELLO_DEFAULT = "SeaCore.Plant.Examples.ContainerShip.Scram"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--modello", default=MODELLO_DEFAULT)
    ap.add_argument("--paralleli", type=int, default=5)
    ap.add_argument("--timeout", type=float, default=1800, help="tempo massimo per caso [s]")
    ap.add_argument("--timeout-rif", type=float, default=None, help="tempo massimo per il riferimento [s] (default: --timeout)")
    ap.add_argument("--riusa", action="store_true", help="ricalcola gli scarti dai CSV e dalla tabella esistenti")
    ap.add_argument("--ricostruisci", metavar="TEMPI.csv",
                    help="come --riusa, ma i tempi vengono da un CSV (solutore,tolleranza,tempo_s,ok) invece che dalla "
                         "tabella: per uno studio interrotto prima di scriverla (passi e jacobiane non disponibili)")
    ap.add_argument("--casi", help="solo questi casi, es. dassl:1e-6,ida:1e-6 (senza riferimento né scarti): tempi di CPU e "
                                    "statistiche in prestazioni_casi.csv, CSV con suffisso _casi; usa l'eseguibile già compilato")
    a = ap.parse_args()
    global VARIABILI
    ipwr = a.modello.endswith("IPWR")
    VARIABILI = VARIABILI_IPWR if ipwr else VARIABILI_PWR
    # cartella per nave e impianto: build/prestazioni[_portacontainer][_ipwr]/
    cartella = ROOT / "build" / ("prestazioni" + ("_portacontainer" if ".ContainerShip." in a.modello else "")
                                 + ("_ipwr" if ipwr else ""))
    t_rif = a.timeout_rif or a.timeout
    if a.casi:
        casi = [(s, float(t)) for s, t in (c.split(":") for c in a.casi.split(","))]
        if not (cartella / a.modello).exists():
            sys.exit(f"FAIL: manca l'eseguibile {cartella / a.modello}: lancia prima lo studio completo")
        with ThreadPoolExecutor(a.paralleli) as ex:
            righe = list(ex.map(lambda c: lancia(a.modello, cartella, *c, a.timeout, "_casi"), casi))
        tab = pd.DataFrame([{k: v for k, v in r.items() if k != "file"} for r in righe])
        print(tab.to_string(index=False, float_format=lambda x: f"{x:.4g}"))
        tab.to_csv(cartella / "prestazioni_casi.csv", index=False)
        return 0
    if a.riusa or a.ricostruisci:
        vecchia = pd.read_csv(a.ricostruisci or cartella / "prestazioni.csv")
        risultati = [{**{k: v for k, v in riga.items() if not k.startswith(("scarto", "var"))},
                      "file": cartella / f"{riga['solutore']}_{riga['tolleranza']:.0e}.csv"}
                     for riga in vecchia.to_dict("records")]
    else:
        t_comp = compila(a.modello, cartella)
        print(f"Compilazione di {a.modello}: {t_comp:.0f} s", flush=True)
        with ThreadPoolExecutor(a.paralleli) as ex:
            risultati = list(ex.map(lambda c: lancia(a.modello, cartella, *c, t_rif if c == RIF else a.timeout),
                                    [RIF] + CASI))
    rif = leggi(risultati[0]["file"])
    if not risultati[0]["ok"]:
        # riferimento incompleto (nave iPWR: dassl 1e-8 a circa 0,02 volte il tempo reale): gli scarti si calcolano
        # sulla finestra comune [0, min(fine del riferimento, fine del caso)], riportata nella colonna finestra_s
        print(f"ATTENZIONE: il riferimento non è arrivato in fondo (t = {rif['time'].max():.0f} s): scarti sulla finestra comune")
    righe = []
    for r in risultati:
        df = leggi(r["file"]) if r["file"].exists() else None
        r["t_fine_s"] = float(df["time"].max()) if df is not None and len(df) else 0.0
        if df is not None and len(df) > 1 and r is not risultati[0]:
            # escursione normalizzante sull'intero riferimento disponibile, scarto sulla finestra comune
            r["finestra_s"] = min(r["t_fine_s"], float(rif["time"].max()))
            w = rif[rif["time"] <= r["finestra_s"]]
            t = w["time"].to_numpy()
            err = {v: np.abs(np.interp(t, df["time"], df[v]) - w[v]) / max(np.ptp(rif[v]), 1e-12) for v in VARIABILI}
            if not risultati[0]["ok"] and r["t_fine_s"] >= T_REGIME:
                # finestra fissa di solo regime, uguale per tutti i casi: confronto delle tolleranze senza i fronti
                reg = t <= T_REGIME
                r["scarto_medio_regime"] = max(np.mean(e[reg]) for e in err.values())
            for nome, f in [("max", np.max), ("medio", np.mean)]:
                scarti = {v: f(e) for v, e in err.items()}
                peggiore = max(scarti, key=scarti.get)
                r[f"scarto_{nome}"], r[f"var_{nome}"] = scarti[peggiore], peggiore.replace("impianto.", "")
        righe.append({k: v for k, v in r.items() if k != "file"})
    if not risultati[0]["ok"]:
        # secondo confronto sull'intero scenario: contro il caso completo più preciso (tolleranza più stretta, dassl a
        # parità), che fa da riferimento per la parte dopo la fine del riferimento vero
        completi = sorted([r for r in risultati[1:] if r["ok"]], key=lambda r: (r["tolleranza"], r["solutore"] != "dassl"))
        if completi:
            r2 = completi[0]
            rif2 = leggi(r2["file"])
            t2 = rif2["time"].to_numpy()
            print(f"Secondo riferimento sull'intero scenario: {r2['solutore']} {r2['tolleranza']:.0e}")
            for riga, r in zip(righe, risultati):
                if r["ok"] and r is not r2:
                    df = leggi(r["file"])
                    err = {v: np.abs(np.interp(t2, df["time"], df[v]) - rif2[v]) / max(np.ptp(rif2[v]), 1e-12) for v in VARIABILI}
                    riga["scarto_medio_vs_" + f"{r2['solutore']}_{r2['tolleranza']:.0e}"] = max(np.mean(e) for e in err.values())
                    riga["scarto_max_vs_" + f"{r2['solutore']}_{r2['tolleranza']:.0e}"] = max(np.max(e) for e in err.values())
    tab = pd.DataFrame(righe)
    pd.set_option("display.width", 200)
    print(tab.to_string(index=False, float_format=lambda x: f"{x:.3g}"))
    tab.to_csv(cartella / "prestazioni.csv", index=False)
    print(f"Tabella: {(cartella / 'prestazioni.csv').relative_to(ROOT)}")
    falliti = [f"{r['solutore']} {r['tolleranza']:.0e}" for r in righe if not r["ok"]]
    if falliti:
        print("Non arrivati in fondo (esito del confronto, non errore dello script):", ", ".join(falliti))
    return 0


if __name__ == "__main__":
    sys.exit(main())
