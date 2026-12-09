#!/usr/bin/env python3
"""Valida Secondary.Components.StodolaTurbine (modello TestTurbina).

- Ellisse di Stodola: m = K_t sqrt(rho_in p_in) sqrt(1 - (p_out/p_in)^2), con K_t dal punto nominale
  (41 kg/s tra 5.4 e 0.5 MPa): portata nominale ritrovata a 0.5 MPa.
- Rendimento di Baumann: eta = 0.87 (1 - (y_in + y_is)/2); potenza all'albero = m (h_in - h_out) = coppia * velocità.
- Legge del cono: a rapporto di espansione fisso e vapore saturo la portata è circa proporzionale alla pressione
  di ammissione (rho_in circa proporzionale a p_in).

Uso: python3 scripts/test_turbine.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCore.Secondary.Examples.TestTurbine"
m_nom, p_nom, p_out_nom = 41.0, 5.4e6, 0.5e6


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()

    print("Caso 1: contropressione da 5.4 a 0.2 MPa")
    # le grandezze costanti (p_in e d_in del caso 1) possono mancare dal CSV
    col = lambda n, x: df[n].to_numpy() if n in df else np.full(len(t), x)
    d0 = df["ap1.d_in"][0] if "ap1.d_in" in df else None
    pi, po = col("ap1.p_in", p_nom), df["ap1.p_out"].to_numpy()
    d = col("ap1.d_in", np.nan) if d0 is not None else col("ap2.d_in", np.nan)[:1].repeat(len(t))
    K = m_nom / np.sqrt(p_nom * d[0] * (1 - (p_out_nom / p_nom) ** 2))
    sel = t > 0.5
    rif = K * np.sqrt(d * pi) * np.sqrt(1 - (po / pi) ** 2)
    # regRoot vicino a Δp nullo e dewDensity vs density(stato): scarto ~1e-5
    v.check("ellisse di Stodola [rel]", np.max(np.abs(df["ap1.m_flow"].to_numpy()[sel] / rif[sel] - 1)), 1e-4)
    i = np.argmin(np.abs(po - p_out_nom))
    v.check("portata nominale a 0.5 MPa [rel]", df["ap1.m_flow"][i] / m_nom - 1, 2e-3)
    eta = 0.87 * (1 - (df["ap1.y_in"] + df["ap1.y_is"]) / 2)
    v.check("rendimento di Baumann", np.max(np.abs(df["ap1.eta"] - eta)), 1e-12)
    Wm = df["generatore1.flange.tau"] * 376.99  # coppia che il generatore assorbe dalla turbina
    v.check("potenza all'albero = m Δh [rel]", np.max(np.abs(Wm[sel] / df["ap1.W"][sel] - 1)), 1e-4)
    print(f"      a 0.5 MPa: portata {df['ap1.m_flow'][i]:.2f} kg/s, potenza {df['ap1.W'][i] / 1e6:.2f} MW, "
          f"rendimento {df['ap1.eta'][i]:.3f}, titolo allo scarico {df['ap1.x_out'][i]:.3f}")

    print("Caso 2: ammissione da 5.4 a 2.7 MPa, rapporto di espansione 0.1")
    r = (df["ap2.m_flow"] / df["ap2.p_in"]).to_numpy()
    v.check("portata / pressione di ammissione circa costante [rel]", np.ptp(r) / r.mean(), 0.02)
    print(f"      portata/pressione: da {r[0] * 1e6:.3f} a {r[-1] * 1e6:.3f} kg/s per MPa")
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
