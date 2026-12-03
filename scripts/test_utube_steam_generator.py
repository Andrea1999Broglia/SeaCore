#!/usr/bin/env python3
"""Valida GeneratoreVapore (parete + lato secondario Åström-Bell) nel banco TestGeneratoreVapore.

Primario imposto: 560 kg/s a 310 °C nei tubi a U (Dittus-Boelter); vapore attraverso una valvola verso 4.5 MPa;
alimento a 140 °C = portata di vapore + correzione proporzionale di livello; a 100 s apertura della valvola +10 %.

- Regime: potenza ceduta dal primario = potenza ricevuta dal secondario = q_s h_s - q_f h_f; q_f = q_s;
  pressione del vapore circa 5.5 MPa; rapporto di circolazione circa 4; pinch (uscita primario - T_sat) positivo.
- Swell: all'aumento del prelievo di vapore il livello prima sale (le bolle nel riser crescono quando la pressione
  scende), poi torna al nominale con la regolazione di prova; la pressione scende.
- Conservazione nel transitorio: ΔM = ∫(q_f - q_s) dt; ΔE = ∫(Q + q_f h_f - q_s h_s) dt.
- PrimarioConGV (primario a 2 anelli con i due GV): P_reattore + P_pompe = Q_GV = potenza del vapore; vapore a
  circa 5.5 MPa; nocciolo 280 -> 310 °C entro 1 K senza tarature.

Uso: python3 scripts/test_utube_steam_generator.py
"""
import sys

import numpy as np
from scipy.integrate import cumulative_trapezoid

from sim import Verifiche, run_model

MOD = "SeaCore.SteamGenerator.Examples.TestUTubeSteamGenerator"
l_nom = 1.5


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    i = np.searchsorted(t, 99.9)
    f = df.iloc[i]

    print("Regime (t = 99.9 s)")
    Qs = f["gv.secondario.q_s"] * f["gv.secondario.h_s"] - f["gv.secondario.q_f"] * f["gv.secondario.h_f"]
    v.check("Q primario (porte) = Q secondario [rel]", f["Q_prim"] / f["gv.Q_secondario"] - 1, 1e-6)
    v.check("Q secondario = q_s h_s - q_f h_f [rel]", f["gv.Q_secondario"] / Qs - 1, 1e-6)
    v.check("alimento = vapore [rel]", f["gv.secondario.q_f"] / f["gv.secondario.q_s"] - 1, 1e-6)
    v.check("pressione del vapore circa 5.5 MPa [MPa]", (f["gv.p_vapore"] - 5.5e6) / 1e6, 0.1)
    v.check("rapporto di circolazione circa 4", f["gv.secondario.rapportoCircolazione"] - 4, 0.5)
    pinch = f["discesa.medium[5].T"] - f["gv.secondario.T_sat"]
    v.check("pinch positivo (uscita primario > T_sat) [K]", float(pinch <= 0), 0)
    print(f"      Q {f['gv.Q_secondario'] / 1e6:.2f} MW, p {f['gv.p_vapore'] / 1e6:.3f} MPa, vapore {f['gv.secondario.q_s']:.2f} kg/s, "
          f"ricircolo {f['gv.secondario.q_dc']:.0f} kg/s (rapporto {f['gv.secondario.rapportoCircolazione']:.2f}), "
          f"titolo al riser {f['gv.secondario.x']:.3f}, vuoto medio {f['gv.secondario.alfa_v']:.3f}; pinch {pinch:.1f} K; "
          f"alpha primario {f['salita.alpha[1]'] / 1e3:.1f} kW/m2K")

    print("Shrink & swell (valvola +10 % a 100 s)")
    lv, p = df["gv.livello"].to_numpy(), df["gv.p_vapore"].to_numpy()
    a = (t > 100) & (t < 115)
    b = (t > 110) & (t < 300)
    print(f"      livello: massimo {lv[a].max():.3f} m a {t[a][np.argmax(lv[a])]:.1f} s, minimo {lv[b].min():.3f} m a "
          f"{t[b][np.argmin(lv[b])]:.1f} s; pressione minima {p.min() / 1e6:.3f} MPa")
    v.check("swell: il livello sale subito dopo il gradino (> +1 cm)", float(lv[a].max() - l_nom <= 0.01), 0)
    v.check("poi il livello torna al nominale entro 5 cm", abs(lv[-1] - l_nom), 0.05)
    v.check("la pressione scende", float(p[t > 100].min() >= p[i]), 0)
    v.check("vapore sotto il pelo libero sempre positivo", float(df["gv.secondario.V_sd"].min() <= 0), 0)

    print("Conservazione nel transitorio")
    q_f, q_s = df["gv.secondario.q_f"].to_numpy(), df["gv.secondario.q_s"].to_numpy()
    dM = df["gv.secondario.M_tot"].to_numpy() - df["gv.secondario.M_tot"][0]
    iM = cumulative_trapezoid(q_f - q_s, t, initial=0)
    v.check("massa: ΔM = ∫(q_f - q_s) [rel]", np.max(np.abs(dM - iM)) / np.max(np.abs(iM)), 2e-3)
    P = (df["gv.Q_secondario"] + q_f * df["gv.secondario.h_f"] - q_s * df["gv.secondario.h_s"]).to_numpy()
    dE = df["gv.secondario.E_tot"].to_numpy() - df["gv.secondario.E_tot"][0]
    iE = cumulative_trapezoid(P, t, initial=0)
    v.check("energia: ΔE = ∫(Q + q_f h_f - q_s h_s) [rel]", np.max(np.abs(dE - iE)) / np.max(np.abs(iE)), 2e-3)

    print("PrimarioConGV (primario con i due GV)")
    df = run_model("SeaCore.SteamGenerator.Examples.LoopPrimaryWithSG")
    f = df.iloc[-1]
    P = f["primario.P_termica"] + f["primario.W_pompe[1]"] + f["primario.W_pompe[2]"]
    Qgv = f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]
    Qv = f["Q_vapore[1]"] + f["Q_vapore[2]"]
    v.check("P_reattore + P_pompe = Q_GV [rel]", P / Qgv - 1, 1e-6)
    v.check("Q_GV = potenza del vapore [rel]", Qgv / Qv - 1, 1e-6)
    v.check("pressione del vapore circa 5.5 MPa [MPa]", (f["gv[1].p_vapore"] - 5.5e6) / 1e6, 0.1)
    v.check("T ingresso nocciolo = 280 °C [K]", f["primario.nocciolo.T_ingresso"] - 553.15, 1.0)
    v.check("T uscita nocciolo = 310 °C [K]", f["primario.nocciolo.T_uscita"] - 583.15, 1.0)
    print(f"      {P / 1e6:.2f} MW al vapore, p {f['gv[1].p_vapore'] / 1e6:.3f} MPa, {f['primario.nocciolo.T_ingresso'] - 273.15:.2f} -> "
          f"{f['primario.nocciolo.T_uscita'] - 273.15:.2f} °C, portata {f['primario.m_flow_anelli[1]']:.1f} kg/s per anello")
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
