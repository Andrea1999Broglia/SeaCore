#!/usr/bin/env python3
"""Valida l'elica serie B (Propulsion.Examples.TestPropeller): acqua libera, n = ±2.5 giri/s, v da -10 a 20 m/s.

- Primo quadrante (0 <= J <= 1): T = rho n^2 D^4 KT(J), Q = rho n^2 D^5 KQ(J), con i polinomi valutati qui in Python
  (coefficienti letti da coefficientiSerieB.mo) e verificati sulla B4-70 con P/D = 1 (valori pubblicati).
- Continuità di spinta e coppia attraverso J = 0 e J = J_lim (prolungamenti lineari).
- Rotazione inversa a velocità nulla: T = -alfaT rho n^2 D^4 KT(0), Q = -alfaQ rho n^2 D^5 KQ(0).
- Rendimento in acqua libera al punto di progetto (J = 0.84): circa 0.67.

Uso: python3 scripts/test_propeller.py
"""
import re
import sys
from pathlib import Path

import numpy as np

from sim import ROOT, Verifiche, run_model

MOD = "SeaCore.Propulsion.Examples.TestPropeller"
rho, D, PD, EAR, Z, n, aT, aQ = 1025.0, 5.5, 1.2, 0.8, 5, 2.5, 0.65, 0.75
w_scia = 0.10


def coefficienti():
    src = (ROOT / "src/SeaCore/Propulsion/Components/bSeriesCoefficients.mo").read_text()
    out = []
    for nome in ("cT", "cQ"):
        blocco = re.search(nome + r"\[\d+, 5\] = \{(.*?)\};", src, re.S).group(1)
        righe = re.findall(r"\{([^{}]*)\}", blocco)
        out.append(np.array([[float(x) for x in r.split(",")] for r in righe]))
    return out


cT, cQ = coefficienti()


def K(c, J, pd=PD, ear=EAR, z=Z):
    return sum(r[0] * J ** r[1] * pd ** r[2] * ear ** r[3] * z ** r[4] for r in c)


def main() -> int:
    v = Verifiche()
    print("Polinomi: controllo sulla B4-70, P/D = 1 (valori pubblicati: KT0 0.455, 10KQ0 0.675, eta max 0.69)")
    v.check("B4-70: KT(0)", K(cT, 0, 1.0, 0.7, 4) - 0.4547, 5e-4)
    v.check("B4-70: 10 KQ(0)", 10 * K(cQ, 0, 1.0, 0.7, 4) - 0.6751, 5e-4)
    Js = np.linspace(0.5, 1.0, 51)
    eta = [J * K(cT, J, 1.0, 0.7, 4) / (2 * np.pi * K(cQ, J, 1.0, 0.7, 4)) for J in Js]
    v.check("B4-70: rendimento massimo", max(eta) - 0.69, 0.01)

    df = run_model(MOD)
    Va = df["elicaAvanti.Va"].to_numpy()
    J = Va / (n * D)
    T, Q = df["elicaAvanti.T"].to_numpy(), df["elicaAvanti.Q"].to_numpy()
    print("Primo quadrante (0 <= J <= 1)")
    sel = (J >= 0) & (J <= 1.0)
    Tr = np.array([rho * n**2 * D**4 * K(cT, j) for j in J[sel]])
    Qr = np.array([rho * n**2 * D**5 * K(cQ, j) for j in J[sel]])
    v.check("spinta = rho n^2 D^4 KT(J) [rel]", np.max(np.abs(T[sel] / Tr - 1)), 1e-9)
    v.check("coppia = rho n^2 D^5 KQ(J) [rel]", np.max(np.abs(Q[sel] / Qr - 1)), 1e-9)
    Jd = 0.84
    eta_d = Jd * K(cT, Jd) / (2 * np.pi * K(cQ, Jd))
    print(f"      rendimento a J = {Jd}: {eta_d:.3f}; J a spinta nulla circa {J[np.argmin(np.abs(T))]:.3f}")
    v.check("rendimento di progetto circa 0.67", eta_d - 0.669, 0.005)

    print("Continuità (passo di campionamento: ΔJ = 0.0021)")
    dT = np.max(np.abs(np.diff(T))) / np.max(np.abs(T))
    dQ = np.max(np.abs(np.diff(Q))) / np.max(np.abs(Q))
    v.check("nessun salto di spinta [rel]", dT, 0.01)
    v.check("nessun salto di coppia [rel]", dQ, 0.01)

    print("Rotazione inversa a velocità nulla")
    i0 = np.argmin(np.abs(Va))
    v.check("spinta = -alfaT rho n^2 D^4 KT(0) [rel]",
            df["elicaIndietro.T"][i0] / (-aT * rho * n**2 * D**4 * K(cT, 0)) - 1, 2e-3)
    v.check("coppia = -alfaQ rho n^2 D^5 KQ(0) [rel]",
            df["elicaIndietro.Q"][i0] / (-aQ * rho * n**2 * D**5 * K(cQ, 0)) - 1, 2e-3)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
