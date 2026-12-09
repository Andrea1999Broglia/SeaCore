#!/usr/bin/env python3
"""Valida SerbatoioBifase + RaffreddamentoAcquaMare come condensatore (modello TestCondensatore).

- Regime: potenza asportata dal mare = m (h_in - h_l) (il condensato esce saturo); T di condensazione dalla ε-NTU:
  T_sat = T_mare + Q/(m_mare cp (1 - exp(-NTU))); pressione = pressione di saturazione (IF97 nel modello).
- Gradino di +5 K sul mare: la temperatura di condensazione sale di circa 5 K (Q quasi invariata) e la pressione sale.
- Massa costante (ingresso = uscita): livello fermo a regime.

Uso: python3 scripts/test_condenser.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCore.Secondary.Examples.TestCondenser"
m, m_mare, cp, UA = 25.0, 1950.0, 4000.0, 6.6e6


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    eps = 1 - np.exp(-UA / (m_mare * cp))
    for tt, T_mare in [(49.9, 298.15), (399.9, 303.15)]:
        f = df.iloc[np.searchsorted(t, tt)]
        Q = f["mare.Q"]
        print(f"t = {tt} s: mare a {T_mare - 273.15:.0f} °C")
        # flusso netto di entalpia = m (h_in - h_l), con il condensato saturo in uscita
        v.check("Q mare = m (h_in - h_l) [rel]", Q / f["condensatore.Hb_flow"] - 1, 1e-6)
        v.check("T condensazione da ε-NTU [K]", f["condensatore.medium.T"] - (T_mare + Q / (m_mare * cp * eps)), 1e-6)
        print(f"      p {f['condensatore.medium.p'] / 1e3:.2f} kPa, T {f['condensatore.medium.T'] - 273.15:.2f} °C, "
              f"Q {Q / 1e6:.2f} MW, mare in uscita {f['mare.T_uscita'] - 273.15:.2f} °C")
    p0, p1 = df["condensatore.medium.p"][np.searchsorted(t, 49.9)], df["condensatore.medium.p"].iloc[-1]
    v.check("mare più caldo: la pressione sale", float(p1 <= p0), 0)
    dT = df["condensatore.medium.T"].iloc[-1] - df["condensatore.medium.T"][np.searchsorted(t, 49.9)]
    v.check("ΔT condensazione circa +5 K [K]", dT - 5, 0.3)
    v.check("livello fermo a regime [m]", np.ptp(df["condensatore.livello"].to_numpy()[t > 200]), 1e-6)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
