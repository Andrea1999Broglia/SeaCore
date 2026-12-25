#!/usr/bin/env python3
"""Dati dei notebook: simula i modelli di ogni gruppo e salva CSV ridotti con la loro provenienza.

Ogni notebook di notebooks/ legge i suoi dati da build/risultati/<gruppo>/ con carica(). I dati si rigenerano con
genera() (o da riga di comando); meta.json registra per ogni modello la data, il commit e un hash del codice di
src/ (file .mo senza commenti e stringhe, package.order; modifiche non committate comprese). Se il codice di src/ è
cambiato dopo la generazione, carica()
avvisa che i dati sono obsoleti: vanno rigenerati e il notebook rieseguito (mappa modello -> notebook in
GRUPPI).

Uso: python3 scripts/risultati.py <gruppo>|all [--modello NomeCorto] [--riusa] [--da-build] [--elenco]
     python3 scripts/risultati.py --equivalente HASH "motivo"   (dati generati col codice HASH dichiarati validi col
     codice attuale: solo dopo aver verificato che i risultati non cambiano, es. modelli piatti e CSV identici; la
     dichiarazione resta in meta.json, voce "equivalenze")
"""
import argparse
import datetime
import functools
import hashlib
import json
import os
import re
import subprocess
import sys
import warnings
from pathlib import Path

import pandas as pd

from grafica import togli
from sim import ROOT, pacchetti_src, riusabile

DATI = ROOT / "build" / "risultati"
PN = "SeaCore"

# Colonne da tenere (regex sul nome, dopo aver tolto il prefisso "impianto."); None = tutte tranne le derivate.
_PRIMARIO = [r"primario\.(P_termica|W_pompe\[\d\]|Q_gv\[\d\]|m_flow_anelli\[\d\]|p_prz|M_totale)",
             r"primario\.nocciolo\.(T_ingresso|T_uscita|T_combustibile|n|portata_rel|P_termica|rho_totale)",
             r"primario\.nocciolo\.(protezioni\.(t_trip|causa)|decadimento\.q|barre\.z|xeno\.rho_Xe|retroazioni\.rho)",
             r"primario\.pressurizzatore\.(livello|p)", r"primario\.anello[12]\.pompa\.(alfa|nu|d|m_flow)",
             r"primario\.anello1\.(gambaFredda2|gambaCalda1)\.medium\[1\]\.d"]
_PRIMARIO_INTEGRALE = [r"primario\.(P_termica|W_pompe|Q_gv\[\d\]|m_flow_gv\[\d\]|m_flow_nocciolo|w_surge|p_prz|M_totale|M_vessel)",
                       r"primario\.pressurizzatore\.(livello|w_spray|M_tot)",
                       r"primario\.nocciolo\.(T_ingresso|T_uscita|n|P_termica)", r"primario\.(camino|downcomer)\.medium\[1\]\.d",
                       r"primario\.pompa\[\d\]\.(alfa|nu|m_flow)", r"nave\.phi"]
_IMPIANTO = _PRIMARIO + [
    r"(f|P_termica|P_turbine|P_elettrica|P_propulsione|P_carichi|P_perdite_gen|Q_mare|W_pompe|v_nodi)",
    r"T_media\.y", r"regBarre\.\w+", r"M_secondario\[\d\]",
    r"gv\[\d\]\.(livello|p_vapore|secondario\.(q_s|q_f|V_sd|h_f|M_tot))", r"linea\[\d\]\.(bypass\.m_flow|m_vapore|W|apertura_\w+)",
    r"alimento\[\d\]\.degasatore\.(medium\.T|livello)", r"linea\[\d\]\.condensatore\.livello",
    r"gen\[\d\]\.P_elettrica", r"rotore\[\d\]\.w", r"diesel\.gen\.P_elettrica", r"logica\.\w+",
    r"(hotel|ausiliari)\.P_assorbita", r"motore\[\d\]\.(P_meccanica|tau|P_resistenza)", r"asse\[\d\]\.w",
    r"elica\[\d\]\.(T|Q|J|P_asse)", r"scafo\.(v|s|R)", r"nave\.\w+",
]
_IMPIANTO_IPWR = _PRIMARIO_INTEGRALE + [
    r"primario\.nocciolo\.(T_combustibile|portata_rel|protezioni\.(t_trip|causa)|decadimento\.q|barre\.z|xeno\.rho_Xe|retroazioni\.rho)",
    r"primario\.pressurizzatore\.(livello|p)", r"primario\.(Q_riscaldatori|apertura_spray)",
    r"(f|P_termica|P_turbine|P_elettrica|P_propulsione|P_carichi|P_perdite_gen|Q_mare|W_pompe|v_nodi)",
    r"T_media\.y", r"regBarre\.\w+", r"regSurriscaldamento\.dT_rif", r"regAlimento\[\d\]\.(portata_\w+|pid\.y)",
    r"protezioni\.(causa|t_intervento)", r"M_secondario\[\d\]", r"isolato\[\d\]",
    r"gv\[\d\]\.(p_vapore|surriscaldamento|T_vapore|M_secondario|Q_secondario|Q_primario|x_uscita)",
    r"linea\[\d\]\.(bypass\.m_flow|m_vapore|W|apertura_\w+)",
    r"alimento\[\d\]\.degasatore\.(medium\.T|livello)", r"linea\[\d\]\.condensatore\.livello",
    r"gen\[\d\]\.P_elettrica", r"rotore\[\d\]\.w", r"diesel\.gen\.P_elettrica", r"logica\.\w+",
    r"(hotel|ausiliari)\.P_assorbita", r"motore\[\d\]\.(P_meccanica|tau|P_resistenza)", r"asse\[\d\]\.w",
    r"elica\[\d\]\.(T|Q|J|P_asse)", r"scafo\.(v|s|R)", r"nave\.\w+",
]
# banco della prova in mare V-C1 di NS Savannah (V-22): primario a 2 anelli, valvole del vapore, retroazioni
_SAVANNAH = _PRIMARIO + [r"gv\[\d\]\.(p_vapore|livello)", r"Q_vapore\[\d\]", r"m_vapore", r"T_media\.y", r"z_cmd\.y",
                         r"valvola\[\d\]\.(opening|m_flow)", r"primario\.nocciolo\.retroazioni\.rho_(D|M)",
                         r"regPressione\.apertura_spray", r"carico\.y\[1\]"]
# portacontainer: in più la resistenza sul quadro (A-EL-04), il limitatore di bassa pressione (A-CTL-17), il blocco
# dell'estrazione delle barre (A-CTL-18) e la reattività totale
_PORTACONTAINER = [r"P_resistenza_quadro", r"limitePressione", r"bloccoEstrazione\.(blocco|sur|sur_misurato|z_cmd)",
                   r"primario\.nocciolo\.rho_totale"]

GRUPPI = {
    "01_component_verification": {
        f"{PN}.Reactor.Examples.{m}": None for m in
        ("TestKinetics", "TestDecayHeat", "TestXenon", "TestXenonQuasiStatic", "TestSamarium", "TestFuel",
         "TestDoppler", "TestRodsScram")
    } | {
        f"{PN}.Environment.Examples.TestShipMotion": None,
    } | {
        f"{PN}.ThermalHydraulics.Examples.{m}": None for m in
        ("TestColumnStatic", "TestColumnHeel", "TestColumnRolling", "TestColumnStagnant",
         "TestPipeHeated", "TestVolume", "TestPump", "TestValve", "TestHeatExchanger", "TestPipeTwoPhase")
    } | {
        f"{PN}.Secondary.Examples.TestTurbine": None,
        f"{PN}.Propulsion.Examples.TestPropeller": None,
    },
    "ipwr/01_components": {
        f"{PN}.ThermalHydraulics.Examples.TestPipeOnceThrough": None,
        f"{PN}.ThermalHydraulics.Examples.BenchmarkSIETFriction": None,
    },
    # notebook del paper SoftwareX (notebooks/softwarex.ipynb, generato da scripts/notebook_sx.py): i modelli delle sue
    # figure che non stanno nei gruppi qui sopra (scram della portacontainer iPWR, prova in mare V-C1 di NS Savannah)
    "softwarex": {
        f"{PN}.Plant.Examples.ContainerShip.ScramIPWR": _IMPIANTO_IPWR + _PORTACONTAINER,
    } | {
        f"{PN}.SteamGenerator.Examples.{m}": _SAVANNAH
        for m in ("LoopPrimarySteamFlowControl", "LoopPrimarySteamFlowControlSavannah",
                  "LoopPrimarySteamFlowControlSavannahNoXe")
    },
    # lo stesso scram con la variante SeaCoreTP (Fig. 3 di SX): gruppo a parte perché il nome corto è lo stesso
    "softwarex_tp": {
        "SeaCoreTP.Plant.Examples.ContainerShip.ScramIPWR": _IMPIANTO_IPWR + _PORTACONTAINER,
    },
}
# Gruppi i cui dati sono tabelle prodotte da uno script (che fa le sue simulazioni): script, tabella prodotta
GRUPPI_SCRIPT = {}
# Opzioni dell'eseguibile con cui i test lanciano alcuni modelli: genera() le passa a run.sh (SIM_FLAGS)
SIM_FLAGS_MODELLO = {}



def solo_codice(testo: str) -> str:
    """Testo Modelica senza commenti e senza il contenuto delle stringhe, spazi normalizzati.

    Commenti, descrizioni e documentazione non cambiano i risultati (traduzione in inglese del 2026-10-05): l'hash di
    src/ li ignora. Il contenuto delle stringhe è ignorato tutto: un percorso di file in una stringa non conta."""
    out, i, n = [], 0, len(testo)
    while i < n:
        if testo.startswith("//", i):
            j = testo.find("\n", i)
            i = n if j < 0 else j
        elif testo.startswith("/*", i):
            j = testo.find("*/", i)
            i = n if j < 0 else j + 2
        elif testo[i] == '"':
            j = i + 1
            while j < n and testo[j] != '"':
                j += 2 if testo[j] == "\\" else 1
            out.append('""')
            i = j + 1
        else:
            out.append(testo[i])
            i += 1
    return " ".join("".join(out).split())


def hash_src(modello: str | None = None) -> str:
    return _hash_pacchetti(tuple(pacchetti_src(modello or PN)))


@functools.lru_cache(maxsize=None)
def _hash_pacchetti(pacchetti: tuple) -> str:
    """Hash del codice dei file di src/ che definiscono i modelli (.mo senza commenti, stringhe e grafica
    (Icon, Placement, Diagram, Line: scripts/grafica.py), package.order).
    Di src/SeaCore/ per i modelli di SeaCore (e senza modello); per quelli del package parallelo SeaCoreTP, che
    dipende anche da SeaCore, di src/SeaCore/ e src/SeaCoreTP/ (sim.pacchetti_src). ThermoPower e TANDEM sono fissati
    al commit di scripts/tandem.py."""
    h = hashlib.sha1()
    for p in sorted(f for d in pacchetti for f in d.rglob("*")):
        if p.is_file() and (p.suffix == ".mo" or p.name == "package.order"):
            h.update(str(p.relative_to(ROOT)).encode())
            h.update(solo_codice(togli(p.read_text())).encode() if p.suffix == ".mo" else p.read_bytes())
    return h.hexdigest()[:12]


def commit() -> str:
    r = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT, capture_output=True, text=True)
    sporco = subprocess.run(["git", "status", "--porcelain", "src/SeaCore"], cwd=ROOT, capture_output=True, text=True).stdout
    return r.stdout.strip() + ("+modifiche" if sporco.strip() else "")


def esperimento(modello: str) -> dict:
    """Annotazione experiment(...) del file .mo del modello."""
    testo = (ROOT / "src" / (modello.replace(".", "/") + ".mo")).read_text()
    m = re.search(r"experiment\s*\(([^)]*)\)", testo)
    return dict(re.findall(r"(\w+)\s*=\s*([-\w.+]+)", m.group(1))) if m else {}


def _meta(gruppo: str) -> dict:
    f = DATI / gruppo / "meta.json"
    return json.loads(f.read_text()) if f.exists() else {}


def corto(modello: str) -> str:
    return modello.rsplit(".", 1)[-1]


def _genera_script(gruppo: str, riusa: bool) -> None:
    """Lancia lo script del gruppo (con --riusa: riusa le sue simulazioni) e copia la tabella con la provenienza."""
    cartella = DATI / gruppo
    cartella.mkdir(parents=True, exist_ok=True)
    meta = _meta(gruppo)
    for nome, (script, tabella, modello, *argomenti) in GRUPPI_SCRIPT[gruppo].items():
        argomenti = argomenti[0] if argomenti else []  # argomenti fissi dello script (es. --modello)
        print(f"[{gruppo}] {script}{' --riusa' if riusa else ''} ...", flush=True)
        r = subprocess.run([sys.executable, str(ROOT / "scripts" / script)] + argomenti + (["--riusa"] if riusa else []),
                           cwd=ROOT, capture_output=True, text=True)
        print(r.stdout[-2000:], flush=True)
        if r.returncode != 0:
            raise RuntimeError(f"{script} non è riuscito")
        df = pd.read_csv(ROOT / tabella)
        df.to_csv(cartella / f"{nome}.csv.gz", index=False)
        meta[nome] = {"modello": modello, "script": script, "riusa": riusa,
                      "data": datetime.datetime.now().isoformat(timespec="seconds"), "commit": commit(),
                      "hash_src": hash_src(modello), "experiment": esperimento(modello), "colonne": len(df.columns),
                      "righe": len(df)}
        (cartella / "meta.json").write_text(json.dumps(meta, indent=1))


def in_corso(modello: str) -> bool:
    """True se l'eseguibile build/<modello> è in esecuzione (da /proc, come scripts/progresso.py)."""
    exe = ROOT / "build" / modello
    for d in Path("/proc").iterdir():
        if d.name.isdigit():
            try:
                if Path(os.readlink(d / "exe").removesuffix(" (deleted)")) == exe:
                    return True
            except OSError:
                pass
    return False


def genera(gruppo: str, modelli=None, riusa: bool = False, da_build: bool = False) -> None:
    """Simula i modelli del gruppo (tutti o quelli in `modelli`, nomi corti) e salva i CSV ridotti.

    Per i gruppi di GRUPPI_SCRIPT lancia lo script; riusa=True gli passa --riusa (solo se le sue simulazioni sono
    state fatte con il src attuale: la provenienza registrata è quella del momento della chiamata). da_build=True: per
    i gruppi di modelli riusa le simulazioni riuscite in build/ più recenti di src/ (sim.riusabile)."""
    if gruppo in GRUPPI_SCRIPT:
        return _genera_script(gruppo, riusa)
    cartella = DATI / gruppo
    cartella.mkdir(parents=True, exist_ok=True)
    meta = _meta(gruppo)
    for modello, filtro in GRUPPI[gruppo].items():
        if modelli and corto(modello) not in modelli:
            continue
        print(f"[{gruppo}] {corto(modello)} ...", flush=True)
        if da_build and riusabile(modello):
            print("      (riuso della simulazione in build/)", flush=True)
            r = subprocess.CompletedProcess([], 0)
        elif in_corso(modello):
            raise RuntimeError(f"{modello} è già in simulazione in build/ (scripts/progresso.py): aspetta che finisca "
                               "invece di rilanciarlo, due run dello stesso modello si sovrascrivono il CSV")
        else:
            env = dict(os.environ, SIM_FLAGS=SIM_FLAGS_MODELLO[modello]) if modello in SIM_FLAGS_MODELLO else None
            r = subprocess.run([str(ROOT / "scripts" / "run.sh"), modello], capture_output=True, text=True, env=env)
        if r.returncode != 0:
            print(r.stdout[-3000:])
            raise RuntimeError(f"run.sh non è riuscito per {modello}")
        csv = ROOT / "build" / f"{modello}_res.csv"
        nomi = [c.strip('"') for c in pd.read_csv(csv, nrows=0).columns]
        if filtro is None:
            tieni = [c for c in nomi if not c.startswith("der(")]
        else:
            schema = re.compile(r"(impianto\.)?(" + "|".join(filtro) + r")")
            tieni = ["time"] + [c for c in nomi if schema.fullmatch(c)]
        df = pd.read_csv(csv, usecols=lambda c: c.strip('"') in set(tieni))
        df.columns = [c.strip('"').removeprefix("impianto.") for c in df.columns]
        df.to_csv(cartella / f"{corto(modello)}.csv.gz", index=False)
        meta[corto(modello)] = {"modello": modello, "data": datetime.datetime.now().isoformat(timespec="seconds"),
                                "commit": commit(), "hash_src": hash_src(modello), "experiment": esperimento(modello),
                                "colonne": len(df.columns), "righe": len(df)}
        (cartella / "meta.json").write_text(json.dumps(meta, indent=1))
        print(f"      {len(df.columns)} colonne, {len(df)} righe", flush=True)


def carica(gruppo: str, nome: str, rigenera: bool = False) -> pd.DataFrame:
    """CSV ridotto di un modello (nome corto); lo genera se manca o se rigenera=True, e avvisa se è obsoleto.

    Se manca (e rigenera=False) riusa una simulazione riuscita in build/ più recente di src/ (come --da-build) e simula
    solo se non c'è: i notebook non rilanciano ore di simulazione né scenari già in corso in build/."""
    f = DATI / gruppo / f"{nome}.csv.gz"
    if rigenera or not f.exists():
        genera(gruppo, [nome], da_build=not rigenera)
    info = _meta(gruppo).get(nome, {})
    if info.get("hash_src") != hash_src(info.get("modello")):
        warnings.warn(f"{gruppo}/{nome}: dati generati con un src diverso da quello attuale "
                      f"(commit {info.get('commit')}, {info.get('data')}): rigenerali", stacklevel=2)
    df = pd.read_csv(f)
    return df.drop_duplicates("time", keep="last").reset_index(drop=True) if "time" in df else df


def registro(percorso: str, ids: str) -> pd.DataFrame:
    """Righe dei registri in docs/ (FINDINGS, LIMITATIONS, ASSUMPTIONS, ...) il cui ID (prima colonna) soddisfa la regex.

    Legge tutte le tabelle markdown del file; restano le colonne delle tabelle in cui stanno le righe trovate, nell'ordine
    del file. Serve ai notebook dei paper per citare i registri senza ricopiarne il testo."""
    righe, intestazione = [], None
    for riga in (ROOT / percorso).read_text().splitlines():
        if not riga.startswith("|"):
            intestazione = None
            continue
        celle = [c.strip() for c in riga.strip().strip("|").split("|")]
        if intestazione is None:
            intestazione = celle
        elif not set("".join(celle)) <= set("-: ") and len(celle) == len(intestazione) \
                and re.fullmatch(ids, celle[0]):
            righe.append(dict(zip(intestazione, celle)))
    if not righe:
        raise ValueError(f"nessuna riga di {percorso} con ID che soddisfa {ids!r}")
    return pd.DataFrame(righe).dropna(axis=1, how="all")


def provenienza(gruppo: str) -> pd.DataFrame:
    """Tabella di provenienza dei dati di un gruppo (per la cella finale dei notebook)."""
    righe = [{"model": k, "generated": v["data"], "commit": v["commit"], "up to date": v["hash_src"] == hash_src(v["modello"]),
              **{k2: v["experiment"].get(k2) for k2 in ("StopTime", "Tolerance")}} for k, v in _meta(gruppo).items()]
    return pd.DataFrame(righe)


def equivalente(vecchio: str, motivo: str, escludi: list[str] | None = None) -> int:
    """Aggiorna hash_src dei dati generati col codice `vecchio` all'hash attuale, registrando la motivazione.

    Per modifiche di src/ che non cambiano i risultati dei modelli già simulati (nuove classi, parametri con lo stesso
    valore), verificate a parte: evita di rilanciare ore di simulazione per avere dati identici. `escludi` ("gruppo/nome
    corto") sono i dati dei modelli modificati, che restano obsoleti e vanno rigenerati."""
    n, escludi = 0, set(escludi or [])
    for g in GRUPPI | GRUPPI_SCRIPT:
        meta = _meta(g)
        for nome, v in meta.items():
            h = hash_src(v["modello"])
            if v["hash_src"] == vecchio and f"{g}/{nome}" not in escludi:
                v.setdefault("equivalenze", []).append({"da": vecchio, "a": h, "motivo": motivo, "commit": commit(),
                                                        "data": datetime.datetime.now().isoformat(timespec="seconds")})
                v["hash_src"] = h
                n += 1
        if meta:
            (DATI / g / "meta.json").write_text(json.dumps(meta, indent=1))
    print(f"{n} dati dichiarati equivalenti a partire da {vecchio}")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("gruppo", nargs="?", default="all")
    ap.add_argument("--modello", action="append", help="nome corto del modello (ripetibile)")
    ap.add_argument("--elenco", action="store_true", help="mostra gruppi, modelli e stato dei dati")
    ap.add_argument("--riusa", action="store_true", help="gruppi 08/09: riusa le simulazioni dello script")
    ap.add_argument("--da-build", action="store_true",
                    help="riusa le simulazioni riuscite in build/ più recenti di src/ (scenari lunghi lanciati in parallelo)")
    ap.add_argument("--equivalente", nargs=2, metavar=("HASH", "MOTIVO"),
                    help="dichiara validi col codice attuale i dati generati col codice HASH (risultati verificati identici)")
    ap.add_argument("--escludi", action="append", metavar="GRUPPO/MODELLO",
                    help="con --equivalente: dati dei modelli modificati, che restano obsoleti (ripetibile)")
    a = ap.parse_args()
    if a.equivalente:
        return equivalente(*a.equivalente, a.escludi)
    if a.elenco:
        for g, mod in (GRUPPI | GRUPPI_SCRIPT).items():
            meta = _meta(g)
            print(g)
            for m in mod:
                info = meta.get(corto(m))
                stato = ("mancante" if info is None else
                         "ok" if info["hash_src"] == hash_src(info.get("modello", m)) else "OBSOLETO")
                print(f"   {corto(m):32s} {stato}")
        return 0
    for g in (GRUPPI | GRUPPI_SCRIPT) if a.gruppo == "all" else [a.gruppo]:
        genera(g, a.modello, a.riusa, a.da_build)
    return 0


if __name__ == "__main__":
    sys.exit(main())
