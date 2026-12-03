#!/usr/bin/env python3
"""Valida Environment.ShipMotion/gEff e ThermalHydraulics.Pipe contro soluzioni in forma chiusa.

- Nave: g0, w, dw ricalcolati indipendentemente con matrici di rotazione (numpy).
- Colonne chiuse: dp = d * gEff(r_medio)·(r_b - r_a), con gEff analitica; anche come ramo stagnante
  (pressioneRelativa=true, m_flow_small = 1e-3 m_nom).
- Tubo riscaldato: bilancio di energia a regime e confronto con Modelica.Fluid.Pipes.DynamicPipe.

Uso: python3 scripts/test_gravity.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

PKG = "SeaCore"
G = 9.80665
deg = np.pi / 180


def Rx(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def Ry(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def moto(t, phi0=0.0, th0=0.0, phiA=0.0, phiT=10.0, thA=0.0, thT=7.0, azA=0.0, azT=8.0):
    """Angoli e accelerazione verticale delle sinusoidi di Environment.ShipMotion."""
    phi = phi0 + phiA * np.sin(2 * np.pi * t / phiT)
    th = th0 + thA * np.sin(2 * np.pi * t / thT)
    az = azA * np.sin(2 * np.pi * t / azT)
    return phi, th, az


def gEff_rif(t, r, **m):
    """gEff indipendente: R = Ry(th)Rx(phi); w dalla derivata numerica di R; dw da quella di w."""
    h = 1e-5

    def R(tt):
        phi, th, _ = moto(tt, **m)
        return Ry(th) @ Rx(phi)

    def w(tt):
        Rd = (R(tt + h) - R(tt - h)) / (2 * h)
        W = R(tt).T @ Rd  # matrice antisimmetrica in terna nave
        return np.array([W[2, 1], W[0, 2], W[1, 0]])

    _, _, az = moto(t, **m)
    g0 = R(t).T @ np.array([0, 0, -(G + az)])
    wv = w(t)
    dw = (w(t + h) - w(t - h)) / (2 * h)
    return g0 - np.cross(dw, r) - np.cross(wv, np.cross(wv, r))


def main() -> int:
    v = Verifiche()

    # --- Nave: gEff in un punto fuori asse, confronto con implementazione indipendente
    print("TestShipMotion")
    m = dict(phiA=20 * deg, phiT=10, thA=5 * deg, thT=7, azA=1, azT=8)
    df = run_model(f"{PKG}.Environment.Examples.TestShipMotion")
    rP = np.array([5, 10, 3])
    err = max(np.max(np.abs(df[[f"gP[{k}]" for k in (1, 2, 3)]].to_numpy()[i] - gEff_rif(t, rP, **m)))
              for i, t in enumerate(df["time"]) if 0.01 < t < df["time"].iloc[-1] - 0.01)
    v.check("gEff(rP) vs rotazioni indipendenti [m/s2]", err, 1e-4)
    err = np.max(np.abs(df["modulo_gO"] - (G + np.array([moto(t, **m)[2] for t in df["time"]]))))
    v.check("|gEff(O)| = g + a_z [m/s2]", err, 1e-9)

    # --- Colonna verticale e inclinata, nave ferma
    print("TestColumnStatic")
    df = run_model(f"{PKG}.ThermalHydraulics.Examples.TestColumnStatic")
    for nome in ("verticale", "inclinato"):
        d = df[[f"{nome}.medium[{i}].d" for i in range(1, 5)]].iloc[-1].mean()
        rif = d * G * 10
        v.check(f"{nome}: dp = d g H [rel]", (df[f"{nome}.dp"].iloc[-1] - rif) / rif, 1e-4)

    # --- Colonna con nave sbandata di 20 gradi
    print("TestColumnHeel")
    df = run_model(f"{PKG}.ThermalHydraulics.Examples.TestColumnHeel")
    d = df[[f"colonna.medium[{i}].d" for i in range(1, 5)]].iloc[-1].mean()
    rif = d * G * 10 * np.cos(20 * deg)
    v.check("sbandata: dp = d g H cos(20°) [rel]", (df["colonna.dp"].iloc[-1] - rif) / rif, 1e-4)

    # --- Colonna fuori asse con rollio, beccheggio e sussulto
    print("TestColumnRolling")
    df = run_model(f"{PKG}.ThermalHydraulics.Examples.TestColumnRolling")
    ra, rb = np.array([5, 10, 10]), np.array([5, 10, 0])
    d = df[[f"colonna.medium[{i}].d" for i in range(1, 5)]].mean(axis=1).to_numpy()
    t = df["time"].to_numpy()
    sel = (t > 0.01) & (t < t[-1] - 0.01)
    rif = np.array([d[i] * gEff_rif(t[i], (ra + rb) / 2, **m) @ (rb - ra) for i in np.where(sel)[0]])
    ampiezza = np.ptp(rif)
    err = np.max(np.abs(df["colonna.dp"].to_numpy()[sel] - rif))
    print(f"  dp medio {rif.mean():.4g} Pa, escursione {ampiezza:.4g} Pa")
    # Gli stati di pressione (~15.5 MPa) sono risolti a Tolerance*p ~ 15 Pa: la tolleranza del
    # confronto è 10*Tolerance*p, cioè ~0.5% dell'escursione.
    v.check("rollio: dp(t) = d gEff(r_medio)·Δr [Pa]", err, 10 * 1e-6 * 15.5e6)

    # --- Ramo stagnante: stati di pressione relativi (pressioneRelativa=true) e m_flow_small = 1e-3 m_nom
    print("TestColumnStagnant")
    df = run_model(f"{PKG}.ThermalHydraulics.Examples.TestColumnStagnant")
    d = df[[f"colonna.medium[{i}].d" for i in range(1, 5)]].mean(axis=1).to_numpy()
    t = df["time"].to_numpy()
    sel = (t > 0.01) & (t < t[-1] - 0.01)
    rif = np.array([d[i] * gEff_rif(t[i], (ra + rb) / 2, **m) @ (rb - ra) for i in np.where(sel)[0]])
    err = np.max(np.abs(df["colonna.dp"].to_numpy()[sel] - rif))
    print(f"  escursione {np.ptp(rif):.4g} Pa; errore {err:.3g} Pa (con stati assoluti: ~70 Pa e m_flow_small 100 volte più grande)")
    v.check("ramo stagnante: dp(t) = d gEff(r_medio)·Δr [Pa]", err, 1.0)

    # --- Tubo riscaldato: bilancio a regime e confronto con DynamicPipe (MSL)
    print("TestPipeHeated")
    df = run_model(f"{PKG}.ThermalHydraulics.Examples.TestPipeHeated")
    t = df["time"]
    for t_reg, Q in ((9.9, 1e6), (40.0, 2e6)):
        i = (t - t_reg).abs().idxmin()
        v.check(f"t={t_reg:g}: m(h_out - h_in) = Q [rel]", (df["Q_assorbito"][i] - Q) / Q, 1e-4)
        v.check(f"t={t_reg:g}: T_out Tubo vs DynamicPipe [K]", df["T_out"][i] - df["T_out_rif"][i], 1e-3)
    err = np.max(np.abs(df["T_out"] - df["T_out_rif"]))
    print(f"  (differenza massima nel transitorio: {err:.3g} K)")

    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
