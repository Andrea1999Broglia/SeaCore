#!/usr/bin/env python3
"""Valida ScambiatoreDiCalore + ParetePiana + Tubo con Dittus-Boelter (modello TestScambiatore).

A regime (prima e dopo un gradino di -30 % sulla portata calda):
- bilancio: potenza ceduta dal lato caldo = potenza ricevuta dal lato freddo;
- epsilon-NTU in controcorrente: UA = somma sui nodi delle resistenze in serie
  1/(alpha1 A1/N) + 1/(2G/N) + 1/(2G/N) + 1/(alpha2 A2/N), con gli alpha simulati;
  C = Q/ΔT su ciascun lato (cp medi); Q = eps C_min (T1_in - T2_in).
  Con N = 20 volumi upwind il modello sottostima di circa il 2 % lo scambiatore continuo (tolleranza 3 %).
- bilancio nodo per nodo (esatto): m1 (h1[i-1] - h1[i]) = UA_i (T1[i] - T2[N+1-i]); verifica la rete di
  resistenze in serie (convezione, parete) e l'accoppiamento in controcorrente.

Uso: python3 scripts/test_heat_exchanger.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCore.ThermalHydraulics.Examples.TestHeatExchanger"
N, L = 20, 10.0
A1s, A2s = 4 * 0.02 / 0.015 * L, 4 * 0.03 / 0.02 * L
G = 16 * A1s / 1.5e-3
T1_in, T2_in = 583.15, 473.15


def eps_controcorrente(ntu, cr):
    if abs(1 - cr) < 1e-9:
        return ntu / (1 + ntu)
    e = np.exp(-ntu * (1 - cr))
    return (1 - e) / (1 - cr * e)


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    for tt, nome in [(49.9, "regime iniziale"), (149.9, "regime dopo il gradino di portata calda")]:
        i = np.searchsorted(t, tt)
        print(f"{nome} (t = {tt} s)")
        Q1, Q2 = df["Q1"][i], df["Q2"][i]
        v.check("Q ceduta = Q ricevuta [rel]", Q1 / Q2 - 1, 1e-6)
        a1 = np.array([df[f"scambiatore.lato1.alpha[{k}]"][i] for k in range(1, N + 1)])
        a2 = np.array([df[f"scambiatore.lato2.alpha[{N + 1 - k}]"][i] for k in range(1, N + 1)])
        UA_i = 1 / (N / (a1 * A1s) + N / G + N / (a2 * A2s))
        UA = np.sum(UA_i)
        T1_out = df[f"scambiatore.lato1.medium[{N}].T"][i]
        T2_out = df[f"scambiatore.lato2.medium[{N}].T"][i]
        C1, C2 = Q1 / (T1_in - T1_out), Q2 / (T2_out - T2_in)
        Cmin, Cmax = min(C1, C2), max(C1, C2)
        eps = eps_controcorrente(UA / Cmin, Cmin / Cmax)
        Q_rif = eps * Cmin * (T1_in - T2_in)
        print(f"      Q = {Q1 / 1e6:.2f} MW, UA = {UA / 1e3:.0f} kW/K, NTU = {UA / Cmin:.2f}, Cr = {Cmin / Cmax:.2f}; "
              f"alpha caldo {a1.mean():.0f}, freddo {a2.mean():.0f} W/m2K; "
              f"uscite {T1_out - 273.15:.1f} / {T2_out - 273.15:.1f} °C")
        v.check("Q = eps-NTU continuo [rel]", Q1 / Q_rif - 1, 0.03)
        m1 = df["scambiatore.lato1.m_flow[1]"][i]
        h1 = np.array([df[f"scambiatore.lato1.medium[{k}].h"][i] for k in range(1, N + 1)])
        h1_in = df["scambiatore.lato1.H_flow[1]"][i] / m1
        q_nodi = m1 * -np.diff(np.concatenate(([h1_in], h1)))
        T1 = np.array([df[f"scambiatore.lato1.medium[{k}].T"][i] for k in range(1, N + 1)])
        T2 = np.array([df[f"scambiatore.lato2.medium[{N + 1 - k}].T"][i] for k in range(1, N + 1)])
        v.check("bilancio nodo per nodo: m Δh = UA_i ΔT [rel]", np.max(np.abs(q_nodi / (UA_i * (T1 - T2)) - 1)), 1e-6)
        v.check("nessun incrocio: T1_out > T2_in e T2_out < T1_in", float(T1_out <= T2_in or T2_out >= T1_in), 0)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
