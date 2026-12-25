#!/usr/bin/env python3
"""SeaCoreTP: GV a tubi a U (SeaCoreTP.SteamGenerator.UTubeSteamGenerator) e primario a 2 anelli con i GV.

- Tutti i controlli di test_utube_steam_generator.py (bilanci, rapporto di circolazione, shrink & swell, conservazione nel
  transitorio, primario con i due GV), con le stesse soglie, sui banchi SeaCoreTP TestUTubeSteamGenerator e
  LoopPrimaryWithSG. Uniche soglie diverse: i bilanci di potenza, 5e-6 invece di 1e-6 (rumore del solutore sui componenti
  ThermoPower, come in test_tp_integral_primary.py).
- Confronto code-to-code con SeaCore sugli stessi banchi: potenza entro l'1 %, pressione del vapore entro 0,05 MPa,
  livello nel transitorio entro 2 cm, temperature del nocciolo entro 1 K.

Uso: python3 scripts/test_tp_utube_sg.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import sys

import numpy as np

import test_utube_steam_generator as sc
from sim import Verifiche, run_model
from test_tp_primary_same_bench import run_tp

SC, TP = "SeaCore.SteamGenerator.Examples", "SeaCoreTP.SteamGenerator.Examples"


class VerificheTP(Verifiche):
    """Stesse verifiche di SeaCore; sui bilanci di potenza la soglia del rumore del solutore di SeaCoreTP."""

    def check(self, nome, errore, tolleranza):
        if tolleranza == 1e-6:
            tolleranza = 5e-6
        super().check(nome, errore, tolleranza)


def banco_tp(modello):
    """Banco SeaCoreTP al posto di quello di SeaCore con lo stesso nome."""
    modello = modello.replace("SeaCore.", "SeaCoreTP.", 1)
    return run_tp(modello) if modello.endswith("LoopPrimaryWithSG") else run_model(modello)


def confronto_gv(a, b):
    """GV isolato (TP-28): a = SeaCoreTP, b = SeaCore TestUTubeSteamGenerator; potenza entro l'1 % in tutto il
    transitorio, pressione del vapore entro 0,05 MPa, livello entro 2 cm."""
    t = np.linspace(0, 400, 4001)
    serie = lambda d, c: np.interp(t, d["time"], d[c])
    Q = serie(a, "gv.Q_secondario") / serie(b, "gv.Q_secondario") - 1
    p = (serie(a, "gv.p_vapore") - serie(b, "gv.p_vapore")) / 1e6
    lv = serie(a, "gv.livello") - serie(b, "gv.livello")
    ver = [("potenza come SeaCore in tutto il transitorio [rel]", np.abs(Q).max(), 0.01),
           ("pressione del vapore come SeaCore [MPa]", np.abs(p).max(), 0.05),
           ("livello come SeaCore [m]", np.abs(lv).max(), 0.02)]
    return ver, dict(Q_tp=a["gv.Q_secondario"].iloc[0], Q_sc=b["gv.Q_secondario"].iloc[0])


def confronto_primario(a, b):
    """Primario a 2 anelli con i due GV (TP-28): valori finali di SeaCoreTP (a) contro SeaCore (b)."""
    fa, fb = a.iloc[-1], b.iloc[-1]
    ver = [("potenza del reattore come SeaCore [rel]", fa["primario.P_termica"] / fb["primario.P_termica"] - 1, 0.01),
           ("pressione del vapore come SeaCore [MPa]", (fa["gv[1].p_vapore"] - fb["gv[1].p_vapore"]) / 1e6, 0.05)]
    for c in ("T_ingresso", "T_uscita"):
        ver.append((f"{c} del nocciolo come SeaCore [K]", fa[f"primario.nocciolo.{c}"] - fb[f"primario.nocciolo.{c}"], 1.0))
    return ver


def main() -> int:
    v = VerificheTP()
    sc.run_model, sc.Verifiche = banco_tp, lambda: v
    sc.main()

    print("Confronto con SeaCore: GV isolato")
    a, b = run_model(f"{TP}.TestUTubeSteamGenerator"), run_model(f"{SC}.TestUTubeSteamGenerator")
    ver, i = confronto_gv(a, b)
    print(f"      a regime {i['Q_tp'] / 1e6:.2f} MW contro {i['Q_sc'] / 1e6:.2f} MW")
    for c in ver:
        v.check(*c)

    print("Confronto con SeaCore: primario con i due GV")
    for c in confronto_primario(run_tp(f"{TP}.LoopPrimaryWithSG"), run_model(f"{SC}.LoopPrimaryWithSG")):
        v.check(*c)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
