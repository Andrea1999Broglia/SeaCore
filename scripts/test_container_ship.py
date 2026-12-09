#!/usr/bin/env python3
"""Valida la propulsione della portacontainer (Propulsion.Examples.TestContainerShip): 1 asse, 2 motori in tandem.

- Regime: velocità e potenza all'asse uguali all'equilibrio elica serie B - carena ricalcolato qui in modo
  indipendente (polinomi di test_propeller, R = k v^2, scia e deduzione costanti) con i dati di
  Propulsion.Data.ContainerShip; i due motori si dividono la coppia a metà; eta_D = (1 - t)/(1 - w) eta0.
- Crash stop (da pieno avanti a 70 % indietro in 120 s dal tempo 300 s, inversione lenta da mercantile): track reach entro 15 lunghezze, criterio
  IMO MSC.137(76) dello spazio d'arresto (REF-99); coppia e potenza di ciascun motore entro i limiti.
- Energia: variazione dell'energia cinetica = integrale di (spinta netta - resistenza) v.

Uso: python3 scripts/test_container_ship.py
"""
import math
import sys

import numpy as np
from scipy.integrate import cumulative_trapezoid
from scipy.optimize import fsolve

import test_propeller as tp
from sim import Verifiche, run_model

MOD = "SeaCore.Propulsion.Examples.TestContainerShip"
# Propulsion.Data.ContainerShip
m_tot, L, k_res, t_ded, w_scia = 89.07e6 * 1.05, 272.9, 14414.0, 0.2160, 0.2216
D, PD, EAR, Z = 9.373, 0.9825, 0.8, 5
w_nom, P_asse, P_mot, tau_max_rel = 91.4 * 2 * math.pi / 60, 49.1e6, 27e6, 1.2
RHO, NODO = 1025.0, 0.514444
L_IMO = 15  # lunghezze (REF-99, §5.3.4)


def equilibrio(w):
    """Velocità della nave e potenza all'asse a regime con l'asse a w [rad/s] (primo quadrante della serie B)."""
    n = w / (2 * math.pi)

    def r(x):
        J = (1 - w_scia) * x[0] / (n * D)
        return [(1 - t_ded) * RHO * D**4 * n**2 * tp.K(tp.cT, J, PD, EAR, Z) - k_res * x[0] ** 2]

    V = fsolve(r, [13.0])[0]
    J = (1 - w_scia) * V / (n * D)
    return V, 2 * math.pi * RHO * D**5 * n**3 * tp.K(tp.cQ, J, PD, EAR, Z)


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    f = df.iloc[np.searchsorted(t, 299)]
    V_rif, P_rif = equilibrio(w_nom)
    print(f"Regime a {w_nom * 60 / (2 * math.pi):.1f} giri/min")
    vn, Pa = f["scafo.v_nodi"], f["elica[1].P_asse"]
    eta0 = f["elica[1].T"] * f["elica[1].Va"] / (f["elica[1].Q"] * f["asse[1].w"])
    etaD = f["scafo.R"] * f["scafo.v"] / (f["elica[1].Q"] * f["asse[1].w"])
    print(f"      {vn:.3f} nodi (atteso {V_rif / NODO:.3f}), {Pa / 1e6:.3f} MW all'asse (atteso {P_rif / 1e6:.3f}), "
          f"J {f['elica[1].J']:.4f}, eta0 {eta0:.3f}, eta_D {etaD:.3f}")
    v.check("velocità = equilibrio serie B - carena [rel]", f["scafo.v"] / V_rif - 1, 1e-4)
    v.check("potenza all'asse = equilibrio serie B - carena [rel]", Pa / P_rif - 1, 1e-4)
    v.check("potenza all'asse = 49.1 MW di progetto [rel]", Pa / P_asse - 1, 2e-3)
    v.check("eta_D = (1 - t)/(1 - w) eta0 [rel]", etaD / ((1 - t_ded) / (1 - w_scia) * eta0) - 1, 2e-3)
    v.check("tandem: coppie uguali nei due motori [rel]",
            np.max(np.abs(df["motore[2].tau"] - df["motore[1].tau"])) / f["motore[1].tau"], 1e-9)

    print("Crash stop")
    sel = t > 300
    vv = df["scafo.v"].to_numpy()
    i = np.argmax(sel & (vv <= 0))
    i300 = np.searchsorted(t, 300)
    t_arr, s_arr = t[i] - 300, df["scafo.s"][i] - df["scafo.s"][i300]
    print(f"      arresto in {t_arr:.0f} s su {s_arr:.0f} m ({s_arr / L:.2f} lunghezze; IMO: al massimo {L_IMO})")
    v.check("la nave si ferma", float(not vv[i] <= 0 < t_arr), 0)
    v.check(f"track reach entro {L_IMO} lunghezze (IMO MSC.137(76)) [lunghezze]", max(0, s_arr / L - L_IMO), 0)
    tau_max = tau_max_rel * P_asse / (2 * w_nom)
    for k in (1, 2):
        tau, lim = df[f"motore[{k}].tau"].to_numpy(), df[f"motore[{k}].tau_lim"].to_numpy()
        v.check(f"motore {k}: coppia entro il limite [rel]", max(0, np.max(np.abs(tau) / lim) - 1), 1e-9)
        v.check(f"motore {k}: coppia entro 1.2 x nominale [rel]", max(0, np.max(np.abs(tau)) / tau_max - 1), 1e-6)
        v.check(f"motore {k}: potenza entro {P_mot / 1e6:.0f} MW [rel]",
                max(0, np.max(np.abs(df[f"motore[{k}].P_meccanica"])) / P_mot - 1), 1e-6)

    print("Energia cinetica")
    F = ((1 - t_ded) * df["elica[1].T"] - df["scafo.R"]).to_numpy()
    dE = 0.5 * m_tot * (vv**2 - vv[0] ** 2)
    iE = cumulative_trapezoid(F * vv, t, initial=0)
    v.check("ΔE cinetica = ∫(spinta netta - R) v [rel]", np.max(np.abs(dE - iE)) / np.max(np.abs(dE)), 2e-3)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
