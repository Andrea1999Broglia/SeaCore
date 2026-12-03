#!/usr/bin/env python3
"""Valida ThermalHydraulics.Volume (modello TestVolume).

- Miscelamento adiabatico a regime: h = (m1 h1 + m2 h2)/(m1 + m2).
- Gradino di -40 K sulla corrente 2: risposta del primo ordine con tau = M/(m1 + m2) (miscelamento perfetto).
- Conservazione: M(t) - M(t0) = integrale della portata netta; U(t) - U(t0) = integrale del flusso di entalpia.
- Volume stagnante in rollio: porta chiusa a portata nulla; battente tra le porte = d [gEff(m_i)·(r_i - r)]_1^2.

Uso: python3 scripts/test_volume.py
"""
import sys

import numpy as np
from scipy.integrate import cumulative_trapezoid

from sim import Verifiche, run_model
from test_gravity import deg, gEff_rif

MOD = "SeaCore.ThermalHydraulics.Examples.TestVolume"
m1, m2 = 50.0, 30.0


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    h = df["miscelatore.medium.h"].to_numpy()
    h1 = df["ingresso1.ports[1].h_outflow"].to_numpy()
    h2 = df["ingresso2.ports[1].h_outflow"].to_numpy()

    print("Miscelamento a regime (t = 9.9 s)")
    i0 = np.searchsorted(t, 9.9)
    hmix = (m1 * h1[i0] + m2 * h2[i0]) / (m1 + m2)
    v.check("h = media pesata sulle portate [rel]", h[i0] / hmix - 1, 1e-6)

    print("Gradino di temperatura sulla corrente 2 (t = 10 s)")
    i10 = np.searchsorted(t, 10.0) + 1
    hf = (m1 * h1[-1] + m2 * h2[-1]) / (m1 + m2)
    tau = df["miscelatore.M"][i10] / (m1 + m2)
    sel = t >= t[i10]
    rif = hf + (h[i10] - hf) * np.exp(-(t[sel] - t[i10]) / tau)
    err = np.max(np.abs(h[sel] - rif)) / abs(h[i10] - hf)
    print(f"      tau = M/(m1 + m2) = {tau:.2f} s, variazione di h {(hf - h[i10]) / 1e3:.1f} kJ/kg")
    v.check("h(t) vs primo ordine [rel su Δh]", err, 0.01)
    v.check("regime finale: h = nuova media pesata [rel]", h[-1] / hf - 1, 1e-4)

    # Dopo il gradino c'è un transitorio di pressione più breve del passo di uscita: si integra da 10.5 s
    print("Conservazione di massa ed energia (10.5..150 s)")
    sel = t >= 10.5
    for nome, stato, flusso in [("massa", "miscelatore.M", "miscelatore.mb_flow"),
                                ("energia", "miscelatore.U", "miscelatore.Hb_flow")]:
        x = df[stato].to_numpy()[sel]
        integ = cumulative_trapezoid(df[flusso].to_numpy()[sel], t[sel], initial=0)
        dx = x - x[0]
        print(f"      variazione di {nome}: {dx[-1]:.4g}")
        v.check(f"{nome}: variazione = integrale del flusso [rel]", np.max(np.abs(dx - integ)) / np.max(np.abs(dx)), 1e-3)

    print("Volume stagnante in rollio (±15°, 10 s)")
    v.check("portata alla porta chiusa [kg/s]", np.max(np.abs(df["stagnante.ports[2].m_flow"])), 0)
    r = np.array([0, 2.0, 0])
    r_p = [np.array([0, 2.0, 1]), np.array([0, 3.0, -1])]
    d = df["stagnante.medium.d"].to_numpy()
    dp = (df["stagnante.ports[2].p"] - df["stagnante.ports[1].p"]).to_numpy()
    m = dict(phiA=15 * deg, phiT=10)
    rif = np.array([d[i] * sum(s * gEff_rif(t[i], (r + rp) / 2, **m) @ (rp - r) for s, rp in zip((-1, 1), r_p))
                    for i in range(len(t))])
    print(f"      battente tra le porte: medio {rif.mean() / 1e3:.2f} kPa, escursione {np.ptp(rif) / 1e3:.2f} kPa")
    v.check("p2 - p1 = battente analitico [Pa]", np.max(np.abs(dp - rif)), 0.1)

    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
