#!/usr/bin/env python3
"""SeaCoreTP: i 7 scenari della nave iPWR della portacontainer su ThermoPower contro la nave SeaCore.

Per ogni scenario di SeaCoreTP.Plant.Examples.ContainerShip (LoadChange, CrashStop, HeavySea, Scram, PumpLoss,
TurbineTrip, Blackout, tutti con l'evento a 1500 s):

- le verifiche fisiche di test_scenarios_ipwr.py sullo scenario SeaCoreTP (stesse funzioni e soglie, importate);
- il confronto code-to-code con lo stesso scenario della nave SeaCore (simulazione in build/):
  tabella di minimo, massimo e valore finale dopo l'evento dei segnali principali, e quattro verifiche sull'esito:
  stesso esito dello scram, potenza del reattore finale entro il 3 % della nominale (5,4 MW), velocità finale entro
  0,5 nodi, frequenza minima entro 0,5 Hz;
- il costo di calcolo contro quello di SeaCore (timeSimulation nei log di run.sh).

Il regime (SteadyStateIPWR e varianti) è in test_tp_ship_ipwr.py. Gli scenari impiegano ore (come SeaCore):
lanciarli in parallelo con scripts/run.sh, poi SIM_RIUSA=1.

La nave usa il modulo GV quasi-statico di SeaCore (TP-D-23). Con --tp e --sc gli stessi controlli sulle varianti con i
moduli GV costruiti sul tubo bifase di ThermoPower: correlazioni ThermoPower (*IPWRTP: LoadChange, CrashStop, HeavySea) e
correlazioni SeaCore (*IPWRSC: anche TurbineTrip e Blackout). Le varianti ci sono solo dove l'alimento del modulo non si
ferma (L-TP-16). Nel crash stop le varianti finiscono senza scram, la nave SeaCore con lo scram (TP-20):
lì si verifica che l'esito resti quello documentato invece dei confronti con SeaCore.

Uso: python3 scripts/test_tp_scenarios_ipwr.py [--tp|--sc] [scenario ...]   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import re
import sys

import numpy as np

ARGOMENTI = [a for a in sys.argv[1:] if a not in ("--tp", "--sc")]
SUFFISSO = "TP" if "--tp" in sys.argv[1:] else "SC" if "--sc" in sys.argv[1:] else ""  # varianti del modulo GV (TP-D-23)
VARIANTI = {"": "modulo GV quasi-statico di SeaCore", "TP": "moduli GV ThermoPower, correlazioni ThermoPower",
            "SC": "moduli GV ThermoPower, correlazioni SeaCore"}
ASSENTI = {"": (), "TP": ("ScramIPWR", "PumpLossIPWR", "TurbineTripIPWR", "BlackoutIPWR"), "SC": ("ScramIPWR", "PumpLossIPWR")}
# esito diverso da SeaCore, documentato: il crash stop delle varianti finisce senza scram (il modulo a volumi finiti
# toglie più calore subito dopo il comando), quello della nave SeaCore con lo scram per sovrapotenza (TP-20). Lì si
# verifica che l'esito resti quello documentato invece dei quattro confronti con SeaCore
ESITO_DIVERSO = {"TP": {"CrashStopIPWR": "TP-20"}, "SC": {"CrashStopIPWR": "TP-20"}}
sys.argv = sys.argv[:1]  # test_scenarios_ipwr legge la nave dagli argomenti: portacontainer
import test_scenarios_ipwr as scenari  # noqa: E402
from sim import ROOT, Verifiche, run_model  # noqa: E402

_carica = scenari.carica
scenari.carica = lambda nome: _carica(nome + SUFFISSO)  # le verifiche di test_scenarios_ipwr usano i nomi base

PKG_TP = "SeaCoreTP.Plant.Examples.ContainerShip"
PKG_SC = "SeaCore.Plant.Examples.ContainerShip"
T_EVENTO = 1500.0
P_NOM = 180e6

# scenario -> funzione di test_scenarios_ipwr con le verifiche fisiche
VERIFICHE = {"LoadChangeIPWR": scenari.variazione_carico, "CrashStopIPWR": scenari.crash_stop,
             "HeavySeaIPWR": scenari.mare_mosso, "ScramIPWR": scenari.scram_manuale,
             "PumpLossIPWR": scenari.perdita_pompa, "TurbineTripIPWR": scenari.scatto_turbina,
             "BlackoutIPWR": scenari.blackout}

# segnali del confronto: etichetta, colonna, scala
SEGNALI = (("reattore [MW]", "P_termica", 1e-6), ("TG totale [MW]", "P_elettrica", 1e-6),
           ("frequenza [Hz]", "f", 1), ("velocità [nodi]", "v_nodi", 1),
           ("vapore GV 1 [MPa]", "gv[1].p_vapore", 1e-6), ("surriscaldamento GV 1 [K]", "gv[1].surriscaldamento", 1),
           ("pressurizzatore [MPa]", "primario.p_prz", 1e-6), ("uscita nocciolo [K]", "primario.nocciolo.T_uscita", 1),
           ("barre", "regBarre.z_cmd", 1))


def tempo_simulazione(modello):
    log = ROOT / "build" / f"run_{modello}.log"
    m = re.search(r"timeSimulation = ([0-9.eE+-]+)", log.read_text(errors="replace")) if log.exists() else None
    return float(m.group(1)) if m else float("nan")


def code_to_code(tp, sc, scram=None):
    """Le quattro verifiche sull'esito contro la nave SeaCore (nome, errore, tolleranza), dopo l'evento a T_EVENTO:
    stesso esito dello scram, reattore finale entro il 3 % della nominale, velocità finale entro 0,5 nodi, frequenza
    minima entro 0,5 Hz. Usate anche da test_tp_loop_pwr_ship.py e dal notebook seacoretp/01_comparison."""
    scram = scram or scenari.scram
    s_tp, s_sc = tp["time"].to_numpy() > T_EVENTO, sc["time"].to_numpy() > T_EVENTO
    return [("stesso esito dello scram di SeaCore", float(bool(scram(tp)) != bool(scram(sc))), 0),
            ("reattore finale come SeaCore [frazione della nominale]",
             (tp["P_termica"].iloc[-1] - sc["P_termica"].iloc[-1]) / P_NOM, 0.03),
            ("velocità finale come SeaCore [nodi]", tp["v_nodi"].iloc[-1] - sc["v_nodi"].iloc[-1], 0.5),
            ("frequenza minima come SeaCore [Hz]", tp["f"].to_numpy()[s_tp].min() - sc["f"].to_numpy()[s_sc].min(), 0.5)]


def confronto(v, nome):
    scenari.PKG = PKG_TP
    tp, t = scenari.carica(nome)
    sc = run_model(f"SeaCore.Plant.Examples.ContainerShip.{nome}").rename(
        columns=lambda c: c.replace("impianto.", ""))
    s_tp, s_sc = t > T_EVENTO, sc["time"].to_numpy() > T_EVENTO
    print("      confronto con SeaCore dopo l'evento:   SeaCoreTP min / max / fine     SeaCore min / max / fine")
    for lab, c, k in SEGNALI:
        a, b = tp[c].to_numpy()[s_tp] * k, sc[c].to_numpy()[s_sc] * k
        print(f"      {lab:28s} {a.min():9.3f} {a.max():9.3f} {a[-1]:9.3f}   {b.min():9.3f} {b.max():9.3f} {b[-1]:9.3f}")
    esito_tp, esito_sc = scenari.scram(tp), scenari.scram(sc)
    print(f"      scram: SeaCoreTP {'sì' if esito_tp else 'no'}, SeaCore {'sì' if esito_sc else 'no'}")
    tp_s, sc_s = tempo_simulazione(f"{PKG_TP}.{nome}{SUFFISSO}"), tempo_simulazione(f"{PKG_SC}.{nome}")
    costo = f"      costo: {tp_s:.0f} s per {t[-1]:.0f} s simulati (SeaCore {sc_s:.0f} s, rapporto {tp_s / sc_s:.2f})"
    rif = ESITO_DIVERSO.get(SUFFISSO, {}).get(nome)
    if rif:
        print(f"      esito diverso da SeaCore, documentato ({rif}): niente confronti code-to-code")
        v.check(f"{nome}: esito documentato in {rif} (SeaCoreTP senza scram, SeaCore con scram)",
                float(esito_tp or not esito_sc), 0)
        print(costo)
        return
    for lab, errore, tolleranza in code_to_code(tp, sc):
        v.check(f"{nome}: {lab}", errore, tolleranza)
    print(costo)


def main() -> int:
    v = Verifiche()
    print(VARIANTI[SUFFISSO])
    for nome in ARGOMENTI or [n for n in VERIFICHE if n not in ASSENTI[SUFFISSO]]:
        print(nome)
        scenari.PKG = PKG_TP
        VERIFICHE[nome](v)
        confronto(v, nome)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
