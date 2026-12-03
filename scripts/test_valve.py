#!/usr/bin/env python3
"""Valida l'uso delle valvole MSL con Kv (modello TestValvola).

Kv [m3/h con 1 bar di acqua] -> Av = Kv * 27.7e-6 m2 (m = Av sqrt(rho dp) a piena apertura). La MSL usa la costante
arrotondata 27.7e-6 invece di 27.78e-6 = 1/3600*sqrt(1000/1e5): portate 0.28 % sotto la definizione esatta di Kv.
- Acqua (ValveIncompressible), dp fissato, apertura da 0.05 a 1:
  lineare m = x Av sqrt(rho dp); equipercentuale m = R^(x-1) Av sqrt(rho dp).
- Vapore saturo (ValveCompressible, ISA/IEC 60534), apertura piena, pressione a valle decrescente:
  x = dp/p, xs = min(x, Fxt), Y = 1 - xs/(3 Fxt), m = Av Y sqrt(rho p xs); oltre x = Fxt la portata è bloccata.

Uso: python3 scripts/test_valve.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCore.ThermalHydraulics.Examples.TestValve"
Kv2Av = 27.7e-6  # Modelica.Fluid.Valves (costante arrotondata)
dp_alim, R, p_vap, Fxt = 2e5, 50.0, 5.5e6, 0.5


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    x = df["lineare.opening"].to_numpy()

    print("Acqua di alimento, Kv = 300, dp = 2 bar")
    m100 = 300 * Kv2Av * np.sqrt(df["d_alim"] * dp_alim)
    v.check("lineare: m = x Av sqrt(rho dp) [rel]", np.max(np.abs(df["lineare.m_flow"] / (x * m100) - 1)), 1e-6)
    v.check("equipercentuale: m = R^(x-1) Av sqrt(rho dp) [rel]",
            np.max(np.abs(df["equipercentuale.m_flow"] / (R ** (x - 1) * m100) - 1)), 1e-6)
    print(f"      portata a piena apertura {m100.iloc[-1]:.1f} kg/s; al 50 %: lineare "
          f"{df['lineare.m_flow'][np.searchsorted(x, 0.5)]:.1f}, equipercentuale "
          f"{df['equipercentuale.m_flow'][np.searchsorted(x, 0.5)]:.1f} kg/s")

    print("Vapore saturo a 5.5 MPa, Kv = 100, Fxt = 0.5")
    xr = df["vapore.dp"].to_numpy() / p_vap
    xs = np.minimum(xr, Fxt)
    Y = 1 - xs / (3 * Fxt)
    rif = 100 * Kv2Av * Y * np.sqrt(df["d_vap"] * p_vap * xs)
    m = df["vapore.m_flow"].to_numpy()
    sel = xr > 0.01
    v.check("m = Av Y sqrt(rho p xs) [rel]", np.max(np.abs(m[sel] / rif[sel] - 1)), 1e-6)
    bloc = xr > Fxt
    v.check("portata bloccata oltre x = Fxt [rel]", np.ptp(m[bloc]) / m[bloc].mean(), 1e-9)
    print(f"      blocco sonico da p_valle = {p_vap * (1 - Fxt) / 1e6:.2f} MPa: portata critica {m[bloc].mean():.2f} kg/s")
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
