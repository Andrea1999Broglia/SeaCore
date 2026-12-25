#!/usr/bin/env python3
"""SeaCoreTP: primario a 2 anelli con GV ideali (SeaCoreTP.Primary.LoopPrimary, TP-D-24).

- Tutti i controlli di test_loop_primary.py (regime, circolazione naturale contro la stima analitica, rollio in
  controfase, coast-down, perdita di una pompa con flusso inverso contro la rete idraulica), con le stesse soglie, sui
  banchi SeaCoreTP, che hanno gli stessi nomi, dati e variabili. Unica soglia diversa: il bilancio di energia, 5e-6
  invece di 1e-6, come in test_tp_integral_primary.py (rumore del solutore sui componenti ThermoPower).
- Confronto code-to-code con SeaCore sugli stessi banchi: portate entro il 2 %, temperature del nocciolo entro 1 K. Nei
  banchi mossi dal galleggiamento (circolazione naturale, coast-down) il confronto è con SeaCore a 10 nodi assiali nel
  nocciolo, come il nocciolo TANDEM (banchi *SeaCore); lo scarto dal nocciolo a 1 nodo, il default di SeaCore, si
  stampa: con un solo nodo upwind tutto il nocciolo è alla temperatura di uscita e il tiraggio è sovrastimato (TP-27).

I banchi si inizializzano con -noHomotopyOnFirstTry (A-TP-NUM-08), passato a run.sh con SIM_FLAGS.

Uso: python3 scripts/test_tp_loop_primary.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import sys

import numpy as np

import test_loop_primary as sc
from sim import Verifiche, run_model
from test_tp_primary_same_bench import run_tp

SC, TP = "SeaCore.Primary.Examples", "SeaCoreTP.Primary.Examples"


class VerificheTP(Verifiche):
    """Stesse verifiche di SeaCore; sui bilanci di energia la soglia del rumore del solutore di SeaCoreTP."""

    def check(self, nome, errore, tolleranza):
        if nome == "P_reattore + P_pompe = Q_GV [rel]":
            tolleranza = 5e-6
        super().check(nome, errore, tolleranza)


RIF_SC = {"LoopPrimarySteadyState": f"{SC}.LoopPrimarySteadyState", "LoopPrimaryPumpLoss": f"{SC}.LoopPrimaryPumpLoss",
          "LoopPrimaryNaturalCirculation": f"{TP}.LoopPrimaryNaturalCirculationSeaCore",
          "LoopPrimaryCoastDown": f"{TP}.LoopPrimaryCoastDownSeaCore"}


def confronto_banco(banco, a, b, uno=None):
    """Code-to-code di un banco (TP-26, TP-27): a = SeaCoreTP, b = riferimento (RIF_SC), uno = SeaCore a 1 nodo nel
    nocciolo (banchi mossi dal galleggiamento) o None. Portate entro il 2 % dell'anello 1, temperature entro 1 K."""
    fa, fb = a.iloc[-1], b.iloc[-1]
    scala = max(abs(fb["primario.m_flow_anelli[1]"]), 1.0)
    ver = []
    for k in (1, 2):
        c = f"primario.m_flow_anelli[{k}]"
        ver.append((f"{banco}: portata dell'anello {k} come SeaCore [rel all'anello 1]", (fa[c] - fb[c]) / scala, 0.02))
    for c in ("T_ingresso", "T_uscita"):
        ver.append((f"{banco}: {c} del nocciolo come SeaCore [K]",
                    fa[f"primario.nocciolo.{c}"] - fb[f"primario.nocciolo.{c}"], 1.0))
    t = np.linspace(0, min(a["time"].iloc[-1], b["time"].iloc[-1]), 400)
    d = np.interp(t, a["time"], a["primario.nocciolo.T_uscita"]) - np.interp(t, b["time"], b["primario.nocciolo.T_uscita"])
    info = dict(tp={k: fa[f"primario.m_flow_anelli[{k}]"] for k in (1, 2)},
                sc={k: fb[f"primario.m_flow_anelli[{k}]"] for k in (1, 2)},
                uno=None if uno is None else uno.iloc[-1]["primario.m_flow_anelli[1]"],
                dT_max=np.abs(d).max(), t_dT_max=t[np.abs(d).argmax()])
    return ver, info


def main() -> int:
    v = VerificheTP()
    sc.PKG, sc.run_model, sc.Verifiche = TP, run_tp, lambda: v
    sc.main()

    print("Confronto con SeaCore (valori finali)")
    rif = RIF_SC
    for banco, modello in rif.items():
        a, b = run_tp(f"{TP}.{banco}"), run_model(modello)
        uno = run_model(f"{SC}.{banco}") if modello.startswith(TP) else None
        ver, i = confronto_banco(banco, a, b, uno)
        if uno is not None:
            print(f"      {banco}: anello 1 {i['uno']:.2f} kg/s con SeaCore a 1 nodo nel nocciolo "
                  f"({100 * (i['tp'][1] / i['uno'] - 1):+.1f} % SeaCoreTP)")
        for k in (1, 2):
            print(f"      {banco}: anello {k} SeaCoreTP {i['tp'][k]:.2f} kg/s, SeaCore {i['sc'][k]:.2f} kg/s")
        for c in ver:
            v.check(*c)
        print(f"      {banco}: uscita del nocciolo, scarto massimo nel transitorio {i['dT_max']:.2f} K a {i['t_dT_max']:.0f} s")
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
