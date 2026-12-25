#!/usr/bin/env python3
"""Regolazioni iPWR senza livello sull'impianto SeaCoreTP: duale di test_controls_ipwr.py (banco
SeaCoreTP.Controls.Examples.ControlsIPWR: regolatori di SeaCore, condivisi, su primario integrale e moduli GV di
SeaCoreTP, valvole di ammissione ValveVap di ThermoPower; gradino di carico -10 % a 300 s, ritorno a 1500 s).

- Gli stessi controlli di test_controls_ipwr.controlli (pressione del vapore, alimento = vapore = richiesta, bilanci di
  potenza, potenza proporzionale al carico, limiti del surriscaldamento, temperatura media, segni, nessuno scram,
  pressurizzatore), tranne il surriscaldamento di regime "circa 25 K": il modulo GV di SeaCoreTP usa le correlazioni di
  ThermoPower (TP-D-14) e dà circa 34 K.
- Contro SeaCore (stesso banco): potenza del reattore ai due regimi entro lo 0,5 %, pressione del pressurizzatore
  entro 0,2 MPa a ogni istante (SeaCoreTP oscilla di più: 15,39–15,63 contro 15,46–15,60 MPa, scarto massimo 0,13);
  il surriscaldamento si stampa.

Uso: python3 scripts/test_tp_controls_ipwr.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import sys

import numpy as np

from sim import Verifiche, run_model
from test_controls_ipwr import MOD as SC, controlli, media

TP = "SeaCoreTP.Controls.Examples.ControlsIPWR"


def confronto(tp, sc):
    """SeaCoreTP contro SeaCore sullo stesso banco."""
    ver, info = [], {}
    for nome, t0, t1 in (("carico 90 %", 1400, 1500), ("carico 100 %", 2600, 2700)):
        P_tp, P_sc = media(tp, "primario.P_termica", t0, t1), media(sc, "primario.P_termica", t0, t1)
        ver.append((f"{nome}: potenza del reattore vs SeaCore [rel]", P_tp / P_sc - 1, 5e-3))
        info[nome] = (media(tp, "gv[1].surriscaldamento", t0, t1), media(sc, "gv[1].surriscaldamento", t0, t1))
    t = tp["time"].to_numpy()
    p_sc = np.interp(t, sc["time"].to_numpy(), sc["primario.p_prz"].to_numpy())
    ver.append(("pressione del pressurizzatore vs SeaCore [MPa]", np.max(np.abs(tp["primario.p_prz"] - p_sc)) / 1e6, 0.2))
    return ver, info


def main() -> int:
    v = Verifiche()
    tp = run_model(TP)
    controlli(tp, v.check, s_rif=None, alimento="regAlimento[1].portata_alimento")
    print("Contro SeaCore")
    ver, info = confronto(tp, run_model(SC))
    for nome, (s_tp, s_sc) in info.items():
        print(f"      {nome}: surriscaldamento {s_tp:.1f} K (SeaCore {s_sc:.1f} K)")
    for c in ver:
        v.check(*c)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
