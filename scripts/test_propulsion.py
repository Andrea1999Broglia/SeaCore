#!/usr/bin/env python3
"""Valida la propulsione della nave militare (Propulsion.Examples.TestPropulsion): 2 assi, motori su quadro ideale,
eliche serie B, scafo.

REGRESSIONE: solo nave militare. La propulsione della portacontainer, nave di default della regressione, è
verificata da test_container_ship.py sullo stesso banco (TestContainerShip estende TestPropulsion); test_all.sh esegue
questo script solo con NAVE=militare.

- Regime a 150 giri/min: velocità circa 25 nodi e circa 22.9 MW per asse (punto di progetto); rendimento propulsivo
  R v / (2 Q w) = (1 - t)/(1 - w) eta0, con eta0 = T Va/(Q w) (identità dei coefficienti di scia e deduzione).
- Crash stop (da +150 a -105 giri/min in 30 s dal tempo 300 s): la nave si ferma; tempo e distanza plausibili;
  coppia e potenza del motore entro i limiti.
- Energia: variazione dell'energia cinetica = integrale di (spinta netta - resistenza) v.

Uso: python3 scripts/test_propulsion.py
"""
import sys

import numpy as np
from scipy.integrate import cumulative_trapezoid

from sim import Verifiche, run_model

MOD = "SeaCore.Propulsion.Examples.TestPropulsion"
m_tot, L, t_ded, w_scia = 22e6 * 1.05, 200.0, 0.12, 0.10
P_mot = 25e6


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    f = df.iloc[np.searchsorted(t, 299)]
    print("Regime a 150 giri/min")
    vn, Pa = f["scafo.v_nodi"], f["elica[1].P_asse"]
    eta0 = f["elica[1].T"] * f["elica[1].Va"] / (f["elica[1].Q"] * f["asse[1].w"])
    etaD = f["scafo.R"] * f["scafo.v"] / (2 * f["elica[1].Q"] * f["asse[1].w"])
    print(f"      {vn:.2f} nodi, {Pa / 1e6:.2f} MW per asse, J {f['elica[1].J']:.3f}, eta0 {eta0:.3f}, eta_D {etaD:.3f}")
    v.check("velocità circa 25 nodi [nodi]", vn - 25, 0.3)
    v.check("potenza all'asse circa 22.9 MW [rel]", Pa / 22.9e6 - 1, 0.03)
    v.check("eta_D = (1 - t)/(1 - w) eta0 [rel]", etaD / ((1 - t_ded) / (1 - w_scia) * eta0) - 1, 2e-3)

    print("Crash stop")
    sel = t > 300
    vv = df["scafo.v"].to_numpy()
    i = np.argmax(sel & (vv <= 0))
    i300 = np.searchsorted(t, 300)
    t_arr, s_arr = t[i] - 300, df["scafo.s"][i] - df["scafo.s"][i300]
    print(f"      arresto in {t_arr:.0f} s su {s_arr:.0f} m ({s_arr / L:.1f} lunghezze); a 900 s {df['scafo.v_nodi'].iloc[-1]:.1f} nodi")
    v.check("la nave si ferma entro 60-300 s", float(not 60 < t_arr < 300), 0)
    v.check("distanza di arresto tra 2 e 8 lunghezze", float(not 2 < s_arr / L < 8), 0)
    tau, lim = df["motore[1].tau"].to_numpy(), df["motore[1].tau_lim"].to_numpy()
    v.check("coppia entro il limite [rel]", max(0, np.max(np.abs(tau) / lim) - 1), 1e-9)
    v.check("potenza entro il limite [rel]", max(0, np.max(np.abs(df["motore[1].P_meccanica"])) / P_mot - 1), 1e-6)
    print(f"      potenza elettrica minima {df['P_el'].min() / 1e6:.2f} MW; resistenza di frenatura fino a "
          f"{df['motore[1].P_resistenza'].max() / 1e6:.1f} MW per motore")
    v.check("niente potenza restituita al quadro (resistenza di frenatura) [W]", max(0, -df["P_el"].min()), 1.0)

    print("Energia cinetica")
    F = (2 * (1 - t_ded) * df["elica[1].T"] - df["scafo.R"]).to_numpy()
    dE = 0.5 * m_tot * (vv**2 - vv[0] ** 2)
    iE = cumulative_trapezoid(F * vv, t, initial=0)
    v.check("ΔE cinetica = ∫(spinta netta - R) v [rel]", np.max(np.abs(dE - iE)) / np.max(np.abs(dE)), 2e-3)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
