#!/usr/bin/env python3
"""SeaCoreTP: ThermoPower 3.2 e SeaCore nello stesso circuito (modello TestConnectors).

- Le flange di ThermoPower si collegano direttamente alle FluidPort di SeaCore (A-TP-ARC-02): a regime la portata è la
  stessa in sorgente, tubo ThermoPower, Pipe di SeaCore e pozzo.
- L'adattatore Interfaces.HeatPortsDHTVolumes porta il calore volume per volume (A-TP-ARC-03): ogni volume riceve Q/4,
  l'entalpia sale di Q/w e le temperature delle porte termiche sono quelle del fluido, crescenti lungo il tubo.
- Il Pipe di SeaCore dietro il tubo ThermoPower vede la pressione giusta: salto sulla risalita = battente
  sum(d_seg·g·L_seg) + perdita nominale dp_nom (portata nominale).

Uso: python3 scripts/test_tp_infrastructure.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCoreTP.ThermalHydraulics.Examples.TestConnectors"
W, Q, H_IN, DP_NOM, H_RISALITA, G = 10.0, 1e6, 1.2e6, 1e4, 10.0, 9.80665
L_SEG = H_RISALITA * np.array([1, 2, 2, 2, 1]) / 8  # segmenti del Pipe a 4 nodi: mezzo segmento alle porte


def main() -> int:
    v = Verifiche()
    f = run_model(MOD).iloc[-1]

    print("Portata (regime, t = 50 s)")
    for nome in ["riscaldato.outfl.m_flow", "risalita.port_a.m_flow", "pozzo.flange.m_flow"]:
        w = abs(f[nome])
        v.check(f"|{nome}| = w [rel]", w / W - 1, 1e-6)

    print("Calore attraverso l'adattatore")
    for i in range(1, 5):
        v.check(f"volume {i}: Q/4 [rel]", f[f"riscaldato.wall.Q[{i}]"] / (Q / 4) - 1, 1e-9)
    v.check("h uscita - h ingresso = Q/w [rel]", (f["riscaldato.outfl.h_outflow"] - H_IN) / (Q / W) - 1, 1e-6)
    T = np.array([f[f"calore[{i}].port.T"] for i in range(1, 5)])
    print(f"      T delle porte termiche: {np.round(T - 273.15, 2)} °C")
    v.check("T delle porte crescenti lungo il tubo (ΔT negativi) [K]", max(0.0, -min(np.diff(T))), 0)

    print("Pipe di SeaCore dietro il tubo ThermoPower")
    d = np.array([f[f"risalita.d_seg[{i}]"] for i in range(1, 6)])
    rif = np.sum(d * G * L_SEG) + DP_NOM
    dp = -f["risalita.dp"]  # dp = p_b - p_a del Pipe
    print(f"      salto {dp:.1f} Pa, battente + attrito {rif:.1f} Pa")
    v.check("salto sulla risalita = battente + dp_nom [rel]", dp / rif - 1, 1e-6)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
