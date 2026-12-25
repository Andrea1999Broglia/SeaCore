#!/usr/bin/env python3
"""Confronto con la prova in mare V-C1 di NS Savannah sull'impianto SeaCoreTP: duale di test_savannah.py (REF-129). Banchi SeaCoreTP.SteamGenerator.Examples.LoopPrimarySteamFlowControl[Savannah[NoXe]]: primario a 2 anelli e GV
a tubi a U di SeaCoreTP (F7), valvole di ammissione ValveVap di ThermoPower, regolatori come in SeaCore.

Le stesse tre corse e gli stessi controlli di test_savannah.controlli (portata che segue Savannah, segni, aumento di
T media e di pressione del vapore con i coefficienti di Savannah, bilancio d'energia del modello, rapporto
libreria/Savannah), con le stesse bande. I banchi si inizializzano con -noHomotopyOnFirstTry come gli altri a 2
anelli di SeaCoreTP (A-TP-NUM-11: con l'omotopia l'inizializzazione fallisce). Contro le corse di SeaCore si stampano
potenza, T media e pressione del vapore fra 3 e 6 minuti: l'aumento di T media di SeaCoreTP è circa il 9 % più grande
(nocciolo di TANDEM: temperatura efficace del combustibile e difetto di potenza diversi, A-TP-NEU-05, L-TP-19).

Uso: python3 scripts/test_tp_savannah.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import sys

from sim import Verifiche, run_model
from test_tp_primary_same_bench import run_tp
from test_savannah import CORSE, PKG as SC, confronto, controlli, finale

TP = "SeaCoreTP.SteamGenerator.Examples"


def main() -> int:
    v = Verifiche()
    sim = {k: run_tp(f"{TP}.{k}") for k in CORSE}  # -noHomotopyOnFirstTry, come i banchi a 2 anelli (A-TP-NUM-11)
    ris = confronto(sim)
    ris_sc = confronto({k: run_model(f"{SC}.{k}") for k in CORSE})
    for k, (sv, m) in ris.items():
        f, f_sc = finale(sv, m), finale(*ris_sc[k])
        print(f"{CORSE[k]}: 3-6 min, SeaCoreTP / SeaCore / Savannah: potenza {f['potenza'][1]:.3f} / {f_sc['potenza'][1]:.3f}"
              f" / {f['potenza'][0]:.3f}; ΔT {f['dT'][1]:.2f} / {f_sc['dT'][1]:.2f} / {f['dT'][0]:.2f} K; Δp_v/p "
              f"{f['dp_vapore'][1]:.3f} / {f_sc['dp_vapore'][1]:.3f} / {f['dp_vapore'][0]:.3f}")
    controlli(v.check, ris, sim)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
