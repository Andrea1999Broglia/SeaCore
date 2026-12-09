#!/usr/bin/env python3
"""Valida il primario integrale dell'iPWR (Primary.IntegralPrimary con GV ideali e pressurizzatore nella calotta).

- PrimarioIntegraleRegime: bilancio P_reattore + P_pompe = Q_GV; portata 1120 kg/s; 280 -> 310 °C con la conduttanza
  UA_gv calcolata (non tarata) per nNodi_gv volumi in serie; settori simmetrici; pressione e livello del
  pressurizzatore fermi; massa totale costante.
- PrimarioIntegraleCircolazioneNaturale (2 % di potenza, pompe ferme): portata contro la stima analitica
  K (m/m_nom)^2 = g Δρ H, Δρ = ρ' ΔT, ΔT = P/(m cp), con K = somma delle perdite del percorso (2 settori in parallelo,
  ognuno con 2 pompe ferme in parallelo) e H = distanza verticale tra i centri termici (nocciolo e primo nodo del
  mantello dei GV); confronto con il riferimento a 2 anelli (stessa stima in test_loop_primary.py).
- PrimarioIntegraleRollio (±20°, 10 s): settori ai lati y = ±y_gv, quindi portate dei settori in controfase alla
  frequenza del rollio; nel nocciolo la prima armonica si cancella e resta la seconda.
- PrimarioIntegraleTransitori (pressurizzatore nella calotta): massa totale conservata; segni: secondario +5 K ->
  insurge, livello e pressione in salita, potenza in calo (retroazione del moderatore); riscaldatori +500 kW ->
  pressione in salita; spray aperto -> pressione in discesa.

Uso: python3 scripts/test_integral_primary.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model
from test_loop_primary import armonica

PKG = "SeaCore.Primary.Examples"
G = 9.80665
m_nom, m_settore, dp_pompa, H0 = 1120.0, 560.0, 150e3, 1.25
dp_vessel = 60e3 + 10e3 + 20e3                   # nocciolo + camino + downcomer, alla portata totale
dp_settore = 50e3 + 10e3                         # fascio del GV + aspirazione, alla portata del settore
dp_pompa_ferma = (H0 - 1) * dp_pompa             # pompa bloccata: resistenza (H0 - 1) dp_nom nu^2 alla sua portata
# due pompe in parallelo per settore portano ciascuna metà della portata del settore: stessa perdita del settore a m_settore
z_nocciolo, z_gv_primo = -3.4, 8.0 - 8.0 / 20 / 2   # centro del nocciolo, primo nodo del mantello (20 nodi su 8 m)


def main() -> int:
    v = Verifiche()

    print("IntegralPrimarySteadyState")
    df = run_model(f"{PKG}.IntegralPrimarySteadyState")
    f = df.iloc[-1]
    P, W = f["primario.P_termica"], f["primario.W_pompe"]
    Q = f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]
    v.check("P_reattore + P_pompe = Q_GV [rel]", (P + W) / Q - 1, 1e-6)
    v.check("portata del nocciolo = 1120 kg/s [rel]", f["primario.m_flow_nocciolo"] / m_nom - 1, 0.02)
    v.check("settori simmetrici [rel]", f["primario.m_flow_gv[1]"] / f["primario.m_flow_gv[2]"] - 1, 1e-6)
    v.check("massa dei settori = portata del nocciolo [rel]",
            (f["primario.m_flow_gv[1]"] + f["primario.m_flow_gv[2]"]) / f["primario.m_flow_nocciolo"] - 1, 1e-6)
    v.check("T ingresso nocciolo = 280 °C [K]", f["primario.nocciolo.T_ingresso"] - 553.15, 0.5)
    v.check("T uscita nocciolo = 310 °C [K]", f["primario.nocciolo.T_uscita"] - 583.15, 0.7)
    v.check("massa totale costante [rel]", np.ptp(df["primario.M_totale"]) / f["primario.M_totale"], 1e-6)
    v.check("pressione del pressurizzatore ferma [Pa]", np.ptp(df["primario.p_prz"]), 1e3)
    v.check("livello del pressurizzatore fermo [m]", np.ptp(df["primario.pressurizzatore.livello"]), 1e-3)
    print(f"      portata {f['primario.m_flow_nocciolo']:.1f} kg/s, {f['primario.nocciolo.T_ingresso'] - 273.15:.2f} -> "
          f"{f['primario.nocciolo.T_uscita'] - 273.15:.2f} °C, pompe {W / 1e3:.0f} kW in tutto, "
          f"massa {f['primario.M_totale'] / 1e3:.1f} t")

    print("PrimarioIntegraleCircolazioneNaturale (2 %, pompe ferme)")
    df = run_model(f"{PKG}.IntegralPrimaryNaturalCirculation")
    f = df.iloc[-1]
    m = f["primario.m_flow_nocciolo"]
    P = f["primario.P_termica"]
    v.check("P_reattore = Q_GV [rel]", P / (f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]) - 1, 1e-5)
    v.check("regime: portata ferma negli ultimi 50 s [rel]",
            np.ptp(df["primario.m_flow_nocciolo"][df["time"] > 150]) / m, 1e-4)
    rho_f = f["primario.downcomer.medium[1].d"]
    rho_c = f["primario.camino.medium[1].d"]
    dT = f["primario.nocciolo.T_uscita"] - f["primario.nocciolo.T_ingresso"]
    rho1, cp = (rho_f - rho_c) / dT, P / (m * dT)
    K = (dp_vessel + dp_settore + dp_pompa_ferma) / m_nom**2
    H = z_gv_primo - z_nocciolo
    m_rif = (G * H * rho1 * P / (K * cp)) ** (1 / 3)
    print(f"      portata {m:.2f} kg/s nel nocciolo ({100 * m / m_nom:.1f} %; stima analitica {m_rif:.2f}), "
          f"ΔT nocciolo {dT:.1f} K, Δρ {rho_f - rho_c:.1f} kg/m3, H {H:.1f} m, K {K * m_nom**2 / 1e3:.1f} kPa alla nominale")
    v.check("portata di circolazione naturale vs stima analitica [rel]", m / m_rif - 1, 0.10)

    print("PrimarioIntegraleRollio (±20°, 10 s, circolazione naturale)")
    df = run_model(f"{PKG}.IntegralPrimaryRolling")
    t = df["time"].to_numpy()
    sel = t > 100
    a1, f1 = armonica(t[sel], df["primario.m_flow_gv[1]"].to_numpy()[sel], 10, 1)
    a2, f2 = armonica(t[sel], df["primario.m_flow_gv[2]"].to_numpy()[sel], 10, 1)
    mc = df["primario.m_flow_nocciolo"].to_numpy()[sel]
    c1, _ = armonica(t[sel], mc, 10, 1)
    c2, _ = armonica(t[sel], mc, 10, 2)
    n1, _ = armonica(t[sel], df["primario.nocciolo.n"].to_numpy()[sel], 10, 1)
    n2, _ = armonica(t[sel], df["primario.nocciolo.n"].to_numpy()[sel], 10, 2)
    print(f"      settori: {a1:.3f} e {a2:.3f} kg/s a 1x (fasi {f1:.0f}° e {f2:.0f}°) su {mc.mean() / 2:.1f} kg/s medi; "
          f"nocciolo: {c1:.4f} kg/s a 1x, {c2:.3f} kg/s a 2x; potenza relativa: {n1 / 0.02:.1e} a 1x, {n2 / 0.02:.1e} a 2x")
    v.check("settori in controfase [gradi da 180]", abs(abs((f1 - f2 + 180) % 360 - 180) - 180), 15)
    v.check("settori con la stessa ampiezza [rel]", a1 / a2 - 1, 0.1)
    v.check("nocciolo: prima armonica cancellata (1x / 2x)", c1 / c2, 0.1)

    print("PrimarioIntegraleTransitori (pressurizzatore nella calotta)")
    df = run_model(f"{PKG}.IntegralPrimaryTransients")
    t = df["time"].to_numpy()

    def a(nome, tt):
        return np.interp(tt, t, df[nome].to_numpy())

    M = df["primario.M_totale"]
    v.check("massa totale conservata [rel]", np.ptp(M) / M.iloc[0], 1e-5)
    dp_T, dl_T = a("primario.p_prz", 100) - a("primario.p_prz", 19.9), a("primario.pressurizzatore.livello", 100) - 1
    dP = a("primario.P_termica", 100) / a("primario.P_termica", 19.9) - 1
    w_max = df["primario.w_surge"][(t > 20) & (t < 100)].max()
    print(f"      secondario +5 K: insurge max {w_max:.2f} kg/s, livello {100 * dl_T:+.1f} cm, pressione {dp_T / 1e6:+.3f} MPa, "
          f"potenza {100 * dP:+.1f} %")
    v.check("secondario +5 K: insurge (w_surge > 0)", float(w_max <= 0), 0)
    v.check("secondario +5 K: livello in salita", float(dl_T <= 0), 0)
    v.check("secondario +5 K: pressione in salita", float(dp_T <= 0), 0)
    v.check("secondario +5 K: potenza in calo (retroazione del moderatore)", float(dP >= 0), 0)
    # riscaldatori: pendenza della pressione dopo il gradino rispetto a quella prima (deriva del transitorio termico)
    prima = (a("primario.p_prz", 199.9) - a("primario.p_prz", 150)) / 49.9
    dopo = (a("primario.p_prz", 299.9) - a("primario.p_prz", 250)) / 49.9
    print(f"      riscaldatori +500 kW: dp/dt da {prima:+.0f} a {dopo:+.0f} Pa/s")
    v.check("riscaldatori: la pressione sale più rapidamente", float(dopo <= prima), 0)
    dp_s = a("primario.p_prz", 320) - a("primario.p_prz", 299.9)
    w_s = df["primario.pressurizzatore.w_spray"][(t > 300) & (t < 320)].mean()
    print(f"      spray {w_s:.1f} kg/s per 20 s: pressione {dp_s / 1e6:+.3f} MPa")
    v.check("spray: pressione in discesa", float(dp_s >= 0), 0)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
