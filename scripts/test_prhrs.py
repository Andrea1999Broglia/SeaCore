#!/usr/bin/env python3
"""Valida il PRHRS di un modulo GV once-through (SteamGenerator.Examples.TestPRHRS, A-SG-09).

Modulo GV al punto di progetto fino allo scram (300 s); poi primario al 10 % della portata e a 295 °C, e 5 s dopo il
segnale alimento e vapore principali isolati e valvola del PRHRS aperta (sequenza di SMART, REF-30, REF-31).
- Prima dello scram il PRHRS è fermo: portata di trafilamento trascurabile, GV al punto di progetto.
- Dopo l'isolamento si avvia la circolazione naturale verso il GV (portata positiva) e la potenza verso la vasca va a
  regime, dell'ordine della capacità di progetto (2 % di 180 MW).
- Circuito chiuso GV + PRHRS: massa costante; energia interna del fluido = integrale di (potenza dalla parete del GV -
  potenza alla vasca), perché le linee sono adiabatiche e il volume è fisso.
- Pressione del circuito entro limiti fisici (positiva, sotto la pressione di progetto del secondario).

Uso: python3 scripts/test_prhrs.py
"""
import sys

import numpy as np
from scipy.integrate import cumulative_trapezoid

from sim import Verifiche, run_model

MOD = "SeaCore.SteamGenerator.Examples.TestPRHRS"
T_SCRAM, RITARDO, T_VALVOLE = 300.0, 5.0, 2.0
Q_NOM = 0.02 * 180e6


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    prima = (t > T_SCRAM - 100) & (t < T_SCRAM)
    isolato = t > T_SCRAM + RITARDO + 10 * T_VALVOLE
    fine = t > t[-1] - 300

    print("Prima dello scram (PRHRS fermo)")
    m_leak = np.abs(df["prhrs.m_flow"].to_numpy()[prima]).max()
    sh = df["gv.surriscaldamento"].to_numpy()[prima].mean()
    print(f"      trafilamento max {m_leak:.2e} kg/s, surriscaldamento {sh:.1f} K")
    v.check("PRHRS fermo: trafilamento < 1 % della portata di progetto [kg/s]", max(0, m_leak - 0.015), 0)
    v.check("GV al punto di progetto: surriscaldamento 20-32 K", 0 if 20 <= sh <= 32 else 1, 0)

    print("Dopo l'isolamento (circolazione naturale)")
    m = df["prhrs.m_flow"].to_numpy()
    q = df["prhrs.Q_vasca"].to_numpy()
    p = df["gv.p_vapore"].to_numpy()
    m_fine, q_fine = m[fine].mean(), q[fine].mean()
    print(f"      portata finale {m_fine:.3f} kg/s, potenza alla vasca {q_fine / 1e6:.2f} MW "
          f"(capacità {Q_NOM / 1e6:.1f} MW), pressione {p[isolato].min() / 1e6:.2f}..{p[isolato].max() / 1e6:.2f} MPa, "
          f"finale {p[-1] / 1e6:.2f} MPa, vasca {df['prhrs.vasca.T'].to_numpy()[-1] - 273.15:.1f} °C")
    v.check("circolazione naturale verso il GV (portata finale > 0.1 kg/s)", 0 if m_fine > 0.1 else 1, 0)
    v.check("potenza alla vasca tra 0.3 e 2 volte la capacità di progetto", 0 if 0.3 <= q_fine / Q_NOM <= 2 else 1, 0)
    v.check("pressione del circuito positiva e sotto 8 MPa", 0 if 0 < p[isolato].min() and p.max() < 8e6 else 1, 0)

    print("Conservazione nel circuito chiuso GV + PRHRS")
    M = df["M_chiuso"].to_numpy()[isolato]
    v.check("massa costante [rel]", (M.max() - M.min()) / M.mean(), 1e-3)
    ti = t[isolato]
    U = df["U_chiuso"].to_numpy()[isolato]
    qs = df["gv.Q_secondario"].to_numpy()[isolato] - q[isolato]
    E = cumulative_trapezoid(qs, ti, initial=0)
    scala = np.trapz(np.abs(df["gv.Q_secondario"].to_numpy()[isolato]), ti)
    v.check("energia: U(t) - U(t0) = integrale (Q_GV - Q_vasca) [rel]", np.abs(U - U[0] - E).max() / scala, 1e-2)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
