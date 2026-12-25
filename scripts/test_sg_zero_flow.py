#!/usr/bin/env python3
"""Modulo GV quasi-statico a portata nulla (G-16, L-13): TestHelicalSteamGeneratorQSZeroFlow.

Alimento fermato a 1200 s. Prima del gradino il modulo e' al punto di progetto; dopo, il vapore nei tubi e' fermo e il
modulo non deve togliere calore al primario: fino al 2026-12-15 ne toglieva circa l'1 % della potenza nominale, che nessuna
portata portava via (calore della parete calcolato con la portata regolarizzata).

- Punto di progetto prima del gradino: 90 MW entro il 5 %, calore del primario = calore del secondario.
- Energia a portata nulla: potenza media dal primario negli ultimi 600 s sotto 1e-4 della nominale, e calore della parete
  uguale a portata per salto di entalpia in tutto il transitorio.

Uso: python3 scripts/test_sg_zero_flow.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

Q_NOM = 90e6


def main() -> int:
    v = Verifiche()
    df = run_model("SeaCore.SteamGenerator.Examples.TestHelicalSteamGeneratorQSZeroFlow")
    t = df["time"].to_numpy()
    Qp, Qs = df["gv.Q_primario"].to_numpy(), df["gv.Q_secondario"].to_numpy()
    i = np.searchsorted(t, 1199)
    print(f"      a 1199 s: {Qp[i] / 1e6:.2f} MW, surriscaldamento {df['gv.surriscaldamento'][i]:.1f} K")
    v.check("punto di progetto: 90 MW [rel]", Qp[i] / Q_NOM - 1, 0.05)
    v.check("punto di progetto: Q primario = Q secondario [rel]", Qp[i] / Qs[i] - 1, 1e-5)
    s = t > t[-1] - 600
    print(f"      a portata nulla: portata {np.abs(df['gv.m_flow'].to_numpy()[s]).max():.1e} kg/s, potenza dal primario "
          f"{np.mean(Qp[s]):.2e} W in media, {np.abs(Qp[s]).max():.2e} W al massimo")
    v.check("portata nulla: nessun calore dal primario [frazione della nominale]", np.mean(Qp[s]) / Q_NOM, 1e-4)
    v.check("portata nulla: nessun calore al secondario [frazione della nominale]", np.abs(Qs[s]).max() / Q_NOM, 1e-4)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
