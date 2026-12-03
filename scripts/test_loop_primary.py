#!/usr/bin/env python3
"""Valida il circuito primario assemblato (Primary.LoopPrimary con GV ideali a temperatura imposta).

- PrimarioRegime: bilancio P_reattore + P_pompe = Q_GV; portate 560 kg/s per anello; 280 -> 310 °C;
  pressione e livello del pressurizzatore fermi; massa totale costante.
- PrimarioCircolazioneNaturale (2 % di potenza, pompe ferme): portata contro la stima analitica
  K (m/m_nom)^2 = g Δρ H, Δρ = ρ' ΔT, ΔT = (P/2)/(m cp), con K = somma delle perdite del percorso di un anello
  (pompa ferma compresa) e H = distanza verticale tra i centri termici (nocciolo e primo nodo dei tubi del GV).
- PrimarioRollio (±20°, 10 s): anelli speculari, quindi portate degli anelli in controfase alla frequenza del
  rollio; nel nocciolo la prima armonica si cancella e resta la seconda (galleggiamento e centrifuga ∝ cos φ).
- PrimarioCoastDown: scram per bassa portata all'istante previsto dal coast-down analitico
  alfa(t) = 1/(1 + t/T); velocità e portata volumetrica della pompa che seguono alfa nei primi secondi (la portata della
  gamba calda no: il circuito si contrae raffreddandosi e il pressurizzatore scarica nella giunzione dell'anello 1);
  niente ebollizione; circolazione naturale finale.
- PrimarioPerditaPompa: flusso inverso nell'anello fermo; portate finali contro la soluzione idraulica della rete
  (le due pompe alle velocità simulate, due rami in parallelo sul nocciolo). Nota: la pompa 2 non si ferma, gira
  in avanti al 18 % con flusso inverso (limite delle curve a due quadranti, vedi docs/ASSUMPTIONS.md).

Uso: python3 scripts/test_loop_primary.py
"""
import sys

import numpy as np
from scipy.optimize import fsolve

from sim import Verifiche, run_model

PKG = "SeaCore.Primary.Examples"
G = 9.80665
m_nom, dp_pompa, H0 = 560.0, 400e3, 1.25
dp_anello = 30e3 + 200e3 + 30e3 + 30e3          # gamba calda + GV + due tratti di gamba fredda
dp_vessel = 50e3 + 60e3                          # downcomer + nocciolo, alla portata totale 2*m_nom
dp_pompa_ferma = (H0 - 1) * dp_pompa             # pompa bloccata: resistenza (H0 - 1) dp_nom nu^2
J, w_nom, eta = 100.0, 188.5, 0.85


def armonica(t, x, periodo, k):
    w = 2 * np.pi * k / periodo
    x = x - x.mean()
    c, s = 2 * np.mean(x * np.cos(w * t)), 2 * np.mean(x * np.sin(w * t))
    return np.hypot(c, s), np.degrees(np.arctan2(c, s))


def main() -> int:
    v = Verifiche()

    print("LoopPrimarySteadyState")
    df = run_model(f"{PKG}.LoopPrimarySteadyState")
    f = df.iloc[-1]
    P, W = f["primario.P_termica"], f["primario.W_pompe[1]"] + f["primario.W_pompe[2]"]
    Q = f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]
    v.check("P_reattore + P_pompe = Q_GV [rel]", (P + W) / Q - 1, 1e-6)
    v.check("portata anello 1 = 560 kg/s [rel]", f["primario.m_flow_anelli[1]"] / m_nom - 1, 0.01)
    v.check("anelli simmetrici [rel]", f["primario.m_flow_anelli[1]"] / f["primario.m_flow_anelli[2]"] - 1, 1e-6)
    v.check("T ingresso nocciolo = 280 °C [K]", f["primario.nocciolo.T_ingresso"] - 553.15, 0.5)
    v.check("T uscita nocciolo = 310 °C [K]", f["primario.nocciolo.T_uscita"] - 583.15, 0.5)
    v.check("pressione del pressurizzatore ferma [Pa]", np.ptp(df["primario.p_prz"]), 1e3)
    v.check("livello del pressurizzatore fermo [m]", np.ptp(df["primario.pressurizzatore.livello"]), 1e-3)
    v.check("massa totale costante [rel]", np.ptp(df["primario.M_totale"]) / f["primario.M_totale"], 1e-6)
    print(f"      portata {f['primario.m_flow_anelli[1]']:.1f} kg/s, {f['primario.nocciolo.T_ingresso'] - 273.15:.2f} -> "
          f"{f['primario.nocciolo.T_uscita'] - 273.15:.2f} °C, pompe {W / 2e6:.3f} MW ciascuna, "
          f"massa {f['primario.M_totale'] / 1e3:.1f} t")

    print("PrimarioCircolazioneNaturale (2 %, pompe ferme)")
    df = run_model(f"{PKG}.LoopPrimaryNaturalCirculation")
    f = df.iloc[-1]
    m = f["primario.m_flow_anelli[1]"]
    P = f["primario.P_termica"]
    v.check("P_reattore = Q_GV [rel]", P / (f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]) - 1, 1e-5)
    rho_f = f["primario.anello1.gambaFredda2.medium[1].d"]
    rho_c = f["primario.anello1.gambaCalda1.medium[1].d"]
    dT = f["primario.nocciolo.T_uscita"] - f["primario.nocciolo.T_ingresso"]
    rho1, cp = (rho_f - rho_c) / dT, P / 2 / (m * dT)
    K = (dp_anello + dp_vessel + dp_pompa_ferma) / m_nom**2
    H = 0.6 - (-3.4)  # primo nodo dei tubi del GV (NTU per nodo >> 1) - centro del nocciolo
    m_rif = (G * H * rho1 * (P / 2) / (K * cp)) ** (1 / 3)
    print(f"      portata {m:.2f} kg/s per anello (stima analitica {m_rif:.2f}), ΔT nocciolo {dT:.1f} K, "
          f"Δρ {rho_f - rho_c:.1f} kg/m3")
    v.check("portata di circolazione naturale vs stima analitica [rel]", m / m_rif - 1, 0.10)

    print("PrimarioRollio (±20°, 10 s, circolazione naturale)")
    df = run_model(f"{PKG}.LoopPrimaryRolling")
    t = df["time"].to_numpy()
    sel = t > 20
    a1, f1 = armonica(t[sel], df["primario.m_flow_anelli[1]"].to_numpy()[sel], 10, 1)
    a2, f2 = armonica(t[sel], df["primario.m_flow_anelli[2]"].to_numpy()[sel], 10, 1)
    mc = df["primario.nocciolo.portata_rel"].to_numpy()[sel] * 2 * m_nom
    c1, _ = armonica(t[sel], mc, 10, 1)
    c2, _ = armonica(t[sel], mc, 10, 2)
    n1, _ = armonica(t[sel], df["primario.nocciolo.n"].to_numpy()[sel], 10, 1)
    n2, _ = armonica(t[sel], df["primario.nocciolo.n"].to_numpy()[sel], 10, 2)
    print(f"      anelli: {a1:.3f} e {a2:.3f} kg/s a 1x (fasi {f1:.0f}° e {f2:.0f}°); nocciolo: {c1:.4f} kg/s a 1x, "
          f"{c2:.3f} kg/s a 2x; potenza relativa: {n1 / 0.02:.1e} a 1x, {n2 / 0.02:.1e} a 2x")
    v.check("anelli in controfase [gradi da 180]", abs(abs((f1 - f2 + 180) % 360 - 180) - 180), 15)
    v.check("anelli con la stessa ampiezza [rel]", a1 / a2 - 1, 0.1)
    v.check("nocciolo: prima armonica cancellata (1x / 2x)", c1 / c2, 0.1)
    v.check("la potenza è modulata dal rollio (ampiezza 2x > 1e-5 relativa)", float(n2 / 0.02 < 1e-5), 0)

    print("PrimarioCoastDown (pompe spente a 10 s)")
    df = run_model(f"{PKG}.LoopPrimaryCoastDown")
    t = df["time"].to_numpy()
    tau_nom = m_nom / df["primario.anello1.pompa.d"][0] * dp_pompa / (eta * w_nom)
    T = J * w_nom / tau_nom
    t_trip = df["primario.nocciolo.protezioni.t_trip"].iloc[-1]
    t_prev = 10 + T * (1 / 0.85 - 1)
    print(f"      T = {T:.2f} s; scram a {t_trip:.2f} s (previsto dal coast-down {t_prev:.2f} s), "
          f"causa {int(df['primario.nocciolo.protezioni.causa'].iloc[-1])}")
    v.check("causa dello scram = 3 (bassa portata)", df["primario.nocciolo.protezioni.causa"].iloc[-1] - 3, 0)
    v.check("istante dello scram vs coast-down analitico [s]", t_trip - t_prev, 0.3)
    sel = (t > 10) & (t < 20)
    rif = 1 / (1 + (t[sel] - 10) / T)
    v.check("velocità della pompa vs coast-down 1/(1 + t/T) (10-20 s)",
            np.max(np.abs(df["primario.anello1.pompa.alfa"].to_numpy()[sel] - rif)), 0.01)
    v.check("portata volumetrica della pompa vs 1/(1 + t/T) (10-20 s)",
            np.max(np.abs(df["primario.anello1.pompa.nu"].to_numpy()[sel] - rif)), 0.03)
    Tsat = 617.9  # 344.8 °C a 15.5 MPa
    v.check("niente ebollizione: T uscita < T_sat [K]", max(0, df["primario.nocciolo.T_uscita"].max() - Tsat), 0)
    v.check("T uscita sotto la soglia di protezione (330 °C) [K]", max(0, df["primario.nocciolo.T_uscita"].max() - 603.15), 0)
    m_fin = df["primario.m_flow_anelli[1]"].iloc[-1]
    print(f"      T uscita max {df['primario.nocciolo.T_uscita'].max() - 273.15:.1f} °C, combustibile max "
          f"{df['primario.nocciolo.T_combustibile'].max() - 273.15:.0f} °C; a 300 s: portata {m_fin:.1f} kg/s per anello, "
          f"potenza {100 * df['primario.P_termica'].iloc[-1] / 180e6:.2f} %")
    v.check("circolazione naturale a 300 s (portata > 0 in entrambi gli anelli)",
            float(min(m_fin, df["primario.m_flow_anelli[2]"].iloc[-1]) <= 0), 0)

    print("PrimarioPerditaPompa (pompa 2 spenta a 10 s)")
    df = run_model(f"{PKG}.LoopPrimaryPumpLoss")
    f = df.iloc[-1]
    v.check("causa dello scram = 3 (bassa portata)", f["primario.nocciolo.protezioni.causa"] - 3, 0)
    alfa, alfa2 = f["primario.anello1.pompa.alfa"], f["primario.anello2.pompa.alfa"]
    Kl, Kv = dp_anello / m_nom**2, dp_vessel / (2 * m_nom) ** 2

    def dp_p(a, m):  # prevalenza della pompa (densità nominale)
        return dp_pompa * (H0 * a * abs(a) - (H0 - 1) * (m / m_nom) * abs(m / m_nom))

    def rete(x):
        m1, m2 = x
        mc = m1 + m2
        # verso normale di un anello: plenum superiore U -> anello -> anello di ingresso A, quindi
        # p_U - p_A = attrito - prevalenza della pompa; nel vessel p_A - p_U = Kv mc|mc|
        return [dp_p(alfa, m1) - Kl * m1 * abs(m1) - Kv * mc * abs(mc),
                dp_p(alfa2, m2) - Kl * m2 * abs(m2) - Kv * mc * abs(mc)]

    m1r, m2r = fsolve(rete, [600, -100])
    m1, m2 = f["primario.m_flow_anelli[1]"], f["primario.m_flow_anelli[2]"]
    print(f"      anello 1 {m1:.1f} kg/s (rete {m1r:.1f}), anello 2 {m2:.1f} kg/s (rete {m2r:.1f}), "
          f"nocciolo {100 * f['primario.nocciolo.portata_rel']:.1f} % della nominale; velocità pompe {100 * alfa:.2f} % e {100 * alfa2:.1f} %")
    v.check("flusso inverso nell'anello fermo", float(m2 >= 0), 0)
    v.check("portata anello 1 vs soluzione della rete [rel]", m1 / m1r - 1, 0.03)
    v.check("portata anello 2 vs soluzione della rete [rel]", m2 / m2r - 1, 0.03)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
