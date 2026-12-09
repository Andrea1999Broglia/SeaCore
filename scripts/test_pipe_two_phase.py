#!/usr/bin/env python3
"""Valida ThermalHydraulics.Pipe in bifase (modello TestTuboBifase: tubo verticale riscaldato a 5.5 MPa).

- Regime a 1 MW e a 6 MW: bilancio m (h_out - h_in) = P; titolo di uscita confrontato con DynamicPipe.
- Densità all'uscita = modello omogeneo 1/(x/d_v + (1 - x)/d_l).
- Transitorio (rampa 1 -> 6 MW): titolo di uscita confrontato con Modelica.Fluid.Pipes.DynamicPipe.
- Conservazione della massa nel transitorio: M(t) - M(0) = integrale di (m_in - m_out).

Uso: python3 scripts/test_pipe_two_phase.py
"""
import sys

import numpy as np
from scipy.integrate import cumulative_trapezoid

from sim import Verifiche, run_model

MOD = "SeaCore.ThermalHydraulics.Examples.TestPipeTwoPhase"
N, m = 10, 5.0


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    h_in = df["ingresso1.ports[1].h_outflow"][0]
    for tt, P in [(9.9, 1e6), (119.9, 6e6)]:
        i = np.searchsorted(t, tt)
        print(f"Regime a {P / 1e6:.0f} MW (t = {tt} s)")
        h_out = df[f"tubo.medium[{N}].h"][i]
        v.check("m (h_out - h_in) = P [rel]", m * (h_out - h_in) / P - 1, 1e-6)
        x = df["x_out"][i]
        # IF97 calcola la densità bifase con le proprie equazioni di saturazione: scarto ~3e-5 da bubble/dewDensity
        v.check("densità = modello omogeneo [rel]", df[f"tubo.medium[{N}].d"][i] / df["d_omogenea"][i] - 1, 1e-4)
        v.check("titolo vs DynamicPipe", x - df["x_out_rif"][i], 2e-3)
        print(f"      titolo di uscita {x:.4f} (DynamicPipe {df['x_out_rif'][i]:.4f}), densità {df[f'tubo.medium[{N}].d'][i]:.1f} kg/m3, "
              f"massa {df['M_tot'][i]:.2f} kg, Δp {df['tubo.dp'][i] / 1e3:.1f} kPa")

    print("Transitorio 1 -> 6 MW")
    v.check("titolo di uscita vs DynamicPipe (max)", np.max(np.abs(df["x_out"] - df["x_out_rif"])), 0.01)
    dM = df["M_tot"].to_numpy() - df["M_tot"][0]
    integ = cumulative_trapezoid((df["tubo.m_flow[1]"] - df[f"tubo.m_flow[{N + 1}]"]).to_numpy(), t, initial=0)
    print(f"      massa espulsa dal tubo: {-dM[-1]:.2f} kg")
    v.check("massa: ΔM = integrale di (m_in - m_out) [rel]", np.max(np.abs(dM - integ)) / np.max(np.abs(dM)), 2e-3)
    v.check("nodo 1 sottoraffreddato a 1 MW (fase 1)", df["tubo.medium[1].state.phase"][0] - 1, 0)
    v.check("tutti i nodi bifase a 6 MW (fase 2)", np.max(np.abs([df[f"tubo.medium[{k}].state.phase"].iloc[-1] - 2 for k in range(1, N + 1)])), 0)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
