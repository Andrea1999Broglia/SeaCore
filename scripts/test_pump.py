#!/usr/bin/env python3
"""Valida ThermalHydraulics.Pump (modello TestPompa: pompa + tubo con attrito quadratico tra due serbatoi).

- Punto nominale: la curva della pompa incrocia quella del circuito a (m_nom, dp_nom); coppia tau_nom,
  rendimento eta_nom; tutta la potenza all'albero va nel fluido: m (h_b - h_a) = tau w.
- Coast-down a motore staccato: con attrito quadratico la portata segue la velocità (nu = alfa), quindi
  tau = tau_nom alfa^2 e J dw/dt = -tau ha soluzione alfa(t) = 1/(1 + (t - t0)/T), T = J w_nom/tau_nom.

Uso: python3 scripts/test_pump.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCore.ThermalHydraulics.Examples.TestPump"
m_nom, dp_nom, w_nom, J, eta, t0 = 560.0, 0.4e6, 188.5, 100.0, 0.85, 10.0


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    i = np.searchsorted(t, 9.9)
    d = df["pompa.d"][i]
    tau_nom = m_nom / d * dp_nom / (eta * w_nom)

    # d_nom = density_pT(p, T) e la densità in aspirazione density(p, h(p, T)) differiscono di 1.5e-5
    # (inversione IF97): il punto di lavoro si sposta di quell'ordine, da cui la tolleranza 5e-5.
    print("Punto nominale (t = 9.9 s)")
    v.check("portata = m_nom [rel]", df["pompa.m_flow"][i] / m_nom - 1, 5e-5)
    v.check("prevalenza = dp_nom [rel]", df["pompa.dp"][i] / dp_nom - 1, 5e-5)
    v.check("coppia = Q dp/(eta w) [rel]", df["pompa.tau_idr"][i] / tau_nom - 1, 5e-5)
    v.check("rendimento W_idr/W_albero = eta_nom", df["pompa.W_idr"][i] / df["pompa.W_albero"][i] - eta, 1e-6)
    Q = df["pompa.m_flow"][i] * (df["pompa.port_b.h_outflow"][i] - df["aspirazione.ports[1].h_outflow"][i])
    v.check("m (h_b - h_a) = tau w [rel]", Q / df["pompa.W_albero"][i] - 1, 1e-5)
    print(f"      coppia {tau_nom:.0f} N·m, potenza all'albero {df['pompa.W_albero'][i] / 1e6:.3f} MW, "
          f"riscaldamento del fluido {Q / (df['pompa.m_flow'][i] * 5.3e3):.3f} K circa")

    print("Coast-down (motore staccato a 10 s)")
    sel = t > t0 + 1e-9
    T = J * w_nom / tau_nom
    alfa = df["pompa.alfa"].to_numpy()[sel]
    rif = 1 / (1 + (t[sel] - t0) / T)
    print(f"      T = J w_nom/tau_nom = {T:.2f} s; velocità a 60 s: {100 * alfa[-1]:.1f} % (analitica {100 * rif[-1]:.1f} %)")
    v.check("alfa(t) vs 1/(1 + t/T)", np.max(np.abs(alfa - rif)), 1e-4)
    v.check("portata relativa = velocità relativa", np.max(np.abs(df["pompa.nu"].to_numpy()[sel] - alfa)), 1e-4)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
