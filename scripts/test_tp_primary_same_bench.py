#!/usr/bin/env python3
"""SeaCoreTP F3, confronto con SeaCore a parità di banco.

Banchi SeaCoreTP.Primary.Examples.IntegralPrimaryNaturalCirculationDirect e ...RollingDirect, uguali a quelli di SeaCore
(SeaCore.Primary.Examples.IntegralPrimaryNaturalCirculation e ...Rolling): regime al 2 % con le pompe ferme fin
dall'inizio, Doppler, moderatore e xeno accesi, rollio di ±20° e 10 s a piena ampiezza da t = 0, 200 s, Tolerance 1e-8.
I banchi SeaCoreTP si inizializzano con -noHomotopyOnFirstTry (A-TP-NUM-08), passato a run.sh con SIM_FLAGS.

- circolazione naturale: regime fermo (potenza e portata negli ultimi 50 s), bilancio P_reattore = Q_GV; portata del
  nocciolo entro il 3 % e temperature del nocciolo entro 1 K da SeaCore;
- rollio: settori in controfase con la stessa ampiezza; prima armonica dei settori entro il 10 % e seconda armonica del
  nocciolo entro il 25 % da SeaCore (negli ultimi 100 s);
- costo di calcolo (timeSimulation dei log di run.sh): si stampa il rapporto SeaCoreTP / SeaCore, senza controllo; ha
  senso solo con i quattro banchi lanciati uno alla volta su una macchina scarica.

Uso: python3 scripts/test_tp_primary_same_bench.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import os
import re
import sys

import numpy as np

from sim import ROOT, Verifiche, run_model
from test_loop_primary import armonica

SC = "SeaCore.Primary.Examples"
TP = "SeaCoreTP.Primary.Examples"
FLAGS_TP = "-noHomotopyOnFirstTry"


def run_tp(model):
    """Banco SeaCoreTP con l'opzione dell'eseguibile di A-TP-NUM-08."""
    os.environ["SIM_FLAGS"] = FLAGS_TP
    try:
        return run_model(model)
    finally:
        del os.environ["SIM_FLAGS"]


def costo(model):
    """timeSimulation [s] dal log di run.sh, None se non c'è."""
    log = ROOT / "build" / f"run_{model}.log"
    m = re.search(r"timeSimulation = ([0-9.eE+-]+)", log.read_text(errors="replace")) if log.exists() else None
    return float(m.group(1)) if m else None


def controlli_circolazione(tp, sc):
    """Circolazione naturale al 2 %: regime fermo e bilancio di SeaCoreTP, portata e temperature del nocciolo contro
    SeaCore (nome, errore, tolleranza). Usate anche dal notebook seacoretp/01_comparison."""
    fs, ft = sc.iloc[-1], tp.iloc[-1]
    sel = tp["time"] > tp["time"].iloc[-1] - 50
    P = ft["primario.P_termica"]
    return [("SeaCoreTP: potenza ferma negli ultimi 50 s [rel]", np.ptp(tp["primario.P_termica"][sel]) / P, 1e-4),
            ("SeaCoreTP: portata ferma negli ultimi 50 s [rel]",
             np.ptp(tp["primario.m_flow_nocciolo"][sel]) / ft["primario.m_flow_nocciolo"], 1e-3),
            ("SeaCoreTP: P_reattore + P_pompe = Q_GV [rel]",
             (P + ft["primario.W_pompe"]) / (ft["primario.Q_gv[1]"] + ft["primario.Q_gv[2]"]) - 1, 1e-4),
            ("vs SeaCore: portata del nocciolo [rel]", ft["primario.m_flow_nocciolo"] / fs["primario.m_flow_nocciolo"] - 1, 0.03),
            ("vs SeaCore: T ingresso nocciolo [K]", ft["primario.nocciolo.T_ingresso"] - fs["primario.nocciolo.T_ingresso"], 1.0),
            ("vs SeaCore: T uscita nocciolo [K]", ft["primario.nocciolo.T_uscita"] - fs["primario.nocciolo.T_uscita"], 1.0)]


def armoniche_rollio(tp, sc):
    """Negli ultimi 100 s del rollio: ampiezza e fase a 1x delle portate dei due settori, portata media e ampiezza a 2x
    del nocciolo, per SeaCore e SeaCoreTP."""
    ris = {}
    for nome, df in (("SeaCore", sc), ("SeaCoreTP", tp)):
        t = df["time"].to_numpy()
        s = t > t[-1] - 100
        a1, f1 = armonica(t[s], df["primario.m_flow_gv[1]"].to_numpy()[s], 10, 1)
        a2, f2 = armonica(t[s], df["primario.m_flow_gv[2]"].to_numpy()[s], 10, 1)
        mc = df["primario.m_flow_nocciolo"].to_numpy()[s]
        c2, _ = armonica(t[s], mc, 10, 2)
        ris[nome] = (a1, a2, f1, f2, mc.mean(), c2)
    return ris


def controlli_rollio(tp, sc):
    """Rollio ±20°, 10 s: settori in controfase e con la stessa ampiezza, armoniche contro SeaCore."""
    ris = armoniche_rollio(tp, sc)
    a1, a2, f1, f2, _, c2 = ris["SeaCoreTP"]
    return [("SeaCoreTP: settori in controfase [gradi da 180]", abs(abs((f1 - f2 + 180) % 360 - 180) - 180), 15),
            ("SeaCoreTP: settori con la stessa ampiezza [rel]", a1 / a2 - 1, 0.1),
            ("vs SeaCore: settori a 1x [rel]", a1 / ris["SeaCore"][0] - 1, 0.10),
            ("vs SeaCore: nocciolo a 2x [rel]", c2 / ris["SeaCore"][5] - 1, 0.25)]


def main() -> int:
    v = Verifiche()

    print("Circolazione naturale al 2 % (pompe ferme dall'inizio, retroazioni e xeno accesi)")
    sc = run_model(f"{SC}.IntegralPrimaryNaturalCirculation")
    tp = run_tp(f"{TP}.IntegralPrimaryNaturalCirculationDirect")
    fs, ft = sc.iloc[-1], tp.iloc[-1]
    for nome, var in (("portata del nocciolo", "primario.m_flow_nocciolo"), ("potenza", "primario.P_termica")):
        print(f"      {nome}: SeaCoreTP {ft[var]:.6g}, SeaCore {fs[var]:.6g} ({100 * (ft[var] / fs[var] - 1):+.2f} %)")
    for nome, var in (("ingresso", "primario.nocciolo.T_ingresso"), ("uscita", "primario.nocciolo.T_uscita")):
        print(f"      T {nome} nocciolo: SeaCoreTP {ft[var] - 273.15:.2f} °C, SeaCore {fs[var] - 273.15:.2f} °C")
    for lab, errore, tolleranza in controlli_circolazione(tp, sc):
        v.check(lab, errore, tolleranza)

    print("Rollio ±20°, 10 s, in circolazione naturale (piena ampiezza da t = 0)")
    sc = run_model(f"{SC}.IntegralPrimaryRolling")
    tp = run_tp(f"{TP}.IntegralPrimaryRollingDirect")
    ris = armoniche_rollio(tp, sc)
    for nome, (a1, a2, f1, f2, mm, c2) in ris.items():
        print(f"      {nome}: settori {a1:.2f} e {a2:.2f} kg/s a 1x (fasi {f1:.0f}° e {f2:.0f}°), nocciolo {mm:.2f} "
              f"kg/s medi e {c2:.2f} kg/s a 2x")
    for lab, errore, tolleranza in controlli_rollio(tp, sc):
        v.check(lab, errore, tolleranza)

    print("Costo di calcolo (timeSimulation; confrontabile solo con i banchi lanciati uno alla volta)")
    for sc_m, tp_m in ((f"{SC}.IntegralPrimaryNaturalCirculation", f"{TP}.IntegralPrimaryNaturalCirculationDirect"),
                       (f"{SC}.IntegralPrimaryRolling", f"{TP}.IntegralPrimaryRollingDirect")):
        cs, ct = costo(sc_m), costo(tp_m)
        if cs and ct:
            print(f"      {tp_m.split('.')[-1]}: SeaCoreTP {ct:.0f} s, SeaCore {cs:.0f} s, rapporto {ct / cs:.1f}")
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
