#!/usr/bin/env python3
"""SeaCoreTP: primario integrale con GV ideali (SeaCoreTP.Primary.IntegralPrimary).
Stessi banchi e stessi riferimenti di test_integral_primary.py (importati), con le differenze dei componenti
ThermoPower e TANDEM dichiarate in docs/SEACORETP.md.

- IntegralPrimarySteadyState: P_reattore + P_pompe = Q_GV; 1120 kg/s e 280 -> 310 °C entro le tolleranze di SeaCore;
  settori simmetrici; pressione, livello e massa fermi.
- IntegralPrimaryNaturalCirculation (2 %, motori spenti a 10 s, A-TP-NUM-07): a regime portata contro la stima
  analitica di test_integral_primary.py, K (m/m_nom)^2 = g Δρ H; pompe di SeaCore (TP-D-13), quindi nella K c'è la
  resistenza della pompa ferma come in test_integral_primary.py.
- IntegralPrimaryRollingDirect (±20°, 10 s, da t = 0 in circolazione naturale, banco a parità di SeaCore, TP-15):
  settori in controfase con la stessa ampiezza, nel nocciolo resta la 2x. Il banco col trip e il rollio da 1000 s
  (IntegralPrimaryRolling, TP-09) non è più nella regressione (8.7 h o più).
- IntegralPrimaryTransients: massa conservata; segni (insurge, livello e pressione in salita, potenza in calo;
  riscaldatori; spray), con il pressurizzatore a due regioni di SeaCore (TP-D-11).

Uso: python3 scripts/test_tp_integral_primary.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model
from test_integral_primary import G, dp_pompa_ferma, dp_settore, dp_vessel, m_nom, z_gv_primo, z_nocciolo
from test_loop_primary import armonica
from test_tp_primary_same_bench import run_tp

PKG = "SeaCoreTP.Primary.Examples"


def controlli_regime(df):
    """IntegralPrimarySteadyState (TP-07): verifiche [(nome, errore, tolleranza)] e valori da stampare."""
    f = df.iloc[-1]
    P, W = f["primario.P_termica"], f["primario.W_pompe"]
    Q = f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]
    # residuo che oscilla di ±370 W su 180 MW (0.16 W a t = 0): rumore del solutore (Tolerance 1e-6)
    ver = [("P_reattore + P_pompe = Q_GV [rel]", (P + W) / Q - 1, 5e-6),
           ("portata del nocciolo = 1120 kg/s [rel]", f["primario.m_flow_nocciolo"] / m_nom - 1, 0.02),
           ("settori simmetrici [rel]", f["primario.m_flow_gv[1]"] / f["primario.m_flow_gv[2]"] - 1, 1e-6),
           ("massa dei settori = portata del nocciolo [rel]",
            (f["primario.m_flow_gv[1]"] + f["primario.m_flow_gv[2]"]) / f["primario.m_flow_nocciolo"] - 1, 1e-6),
           ("T ingresso nocciolo = 280 °C [K]", f["primario.nocciolo.T_ingresso"] - 553.15, 0.5),
           ("T uscita nocciolo = 310 °C [K]", f["primario.nocciolo.T_uscita"] - 583.15, 0.7),
           ("massa totale costante [rel]", np.ptp(df["primario.M_totale"]) / f["primario.M_totale"], 1e-6),
           ("pressione del pressurizzatore ferma [Pa]", np.ptp(df["primario.p_prz"]), 1e3),
           ("livello del pressurizzatore fermo [m]", np.ptp(df["primario.livello_prz"]), 1e-3)]
    info = dict(portata=f["primario.m_flow_nocciolo"], T_in=f["primario.nocciolo.T_ingresso"] - 273.15,
                T_out=f["primario.nocciolo.T_uscita"] - 273.15, W_pompe=W, M=f["primario.M_totale"])
    return ver, info


def controlli_circolazione(df):
    """IntegralPrimaryNaturalCirculation (TP-08): portata a regime contro la stima analitica di test_integral_primary."""
    f = df.iloc[-1]
    m = f["primario.m_flow_nocciolo"]
    P = f["primario.P_termica"]
    rho_f = f["primario.downcomer.tubo.rho[1]"]
    rho_c = f["primario.camino.tubo.rho[1]"]
    dT = f["primario.nocciolo.T_uscita"] - f["primario.nocciolo.T_ingresso"]
    rho1, cp = (rho_f - rho_c) / dT, P / (m * dT)
    K = (dp_vessel + dp_settore + dp_pompa_ferma) / m_nom**2  # pompe di SeaCore (TP-D-13)
    H = z_gv_primo - z_nocciolo
    m_rif = (G * H * rho1 * P / (K * cp)) ** (1 / 3)
    ver = [("P_reattore + P_pompe = Q_GV [rel]",
            (P + f["primario.W_pompe"]) / (f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]) - 1, 1e-5),
           ("regime: portata ferma negli ultimi 50 s [rel]",
            np.ptp(df["primario.m_flow_nocciolo"][df["time"] > df["time"].iloc[-1] - 50]) / m, 1e-4),
           ("portata di circolazione naturale vs stima analitica [rel]", m / m_rif - 1, 0.10)]
    info = dict(m=m, m_rif=m_rif, frazione=m / m_nom, dT=dT, drho=rho_f - rho_c, H=H,
                rpm=f["primario.pompa[1].w"] * 30 / np.pi, K_nom=K * m_nom**2)
    return ver, info


def controlli_transitori(df):
    """IntegralPrimaryTransients (TP-10): massa conservata e segni dei transitori del pressurizzatore."""
    t = df["time"].to_numpy()

    def a(nome, tt):
        return np.interp(tt, t, df[nome].to_numpy())

    M = df["primario.M_totale"]
    dp_T, dl_T = a("primario.p_prz", 100) - a("primario.p_prz", 19.9), a("primario.livello_prz", 100) - 1
    dP = a("primario.P_termica", 100) / a("primario.P_termica", 19.9) - 1
    w_max = df["primario.w_surge"][(t > 20) & (t < 100)].max()
    prima = (a("primario.p_prz", 199.9) - a("primario.p_prz", 150)) / 49.9
    dopo = (a("primario.p_prz", 299.9) - a("primario.p_prz", 250)) / 49.9
    dp_s = a("primario.p_prz", 320) - a("primario.p_prz", 299.9)
    w_s = df["primario.valvolaSpray.w"][(t > 300) & (t < 320)].mean()
    # massa diagnostica dei tubi ThermoPower non esattamente conservata (A-TP-TH-04): soglia 1e-3, fine entro 1e-4
    ver = [("massa totale: escursione [rel]", np.ptp(M) / M.iloc[0], 1e-3),
           ("massa totale: fine = inizio [rel]", (M.iloc[-1] - M.iloc[0]) / M.iloc[0], 1e-4),
           ("secondario +5 K: insurge (w_surge > 0)", float(w_max <= 0), 0),
           ("secondario +5 K: livello in salita", float(dl_T <= 0), 0),
           ("secondario +5 K: pressione in salita", float(dp_T <= 0), 0),
           ("secondario +5 K: potenza in calo (retroazione del moderatore)", float(dP >= 0), 0),
           ("riscaldatori: la pressione sale più rapidamente", float(dopo <= prima), 0),
           ("spray: pressione in discesa", float(dp_s >= 0), 0)]
    info = dict(dM=np.ptp(M), M0=M.iloc[0], w_max=w_max, dl=dl_T, dp=dp_T, dP=dP, dpdt_prima=prima, dpdt_dopo=dopo,
                w_spray=w_s, dp_spray=dp_s)
    return ver, info


def main() -> int:
    v = Verifiche()

    print("IntegralPrimarySteadyState")
    ver, i = controlli_regime(run_model(f"{PKG}.IntegralPrimarySteadyState"))
    for c in ver:
        v.check(*c)
    print(f"      portata {i['portata']:.1f} kg/s, {i['T_in']:.2f} -> {i['T_out']:.2f} °C, pompe {i['W_pompe'] / 1e3:.0f} kW "
          f"in tutto, massa {i['M'] / 1e3:.1f} t")

    print("IntegralPrimaryNaturalCirculation (2 %, motori spenti a 10 s)")
    ver, i = controlli_circolazione(run_model(f"{PKG}.IntegralPrimaryNaturalCirculation"))
    print(f"      portata {i['m']:.2f} kg/s nel nocciolo ({100 * i['frazione']:.1f} %; stima analitica {i['m_rif']:.2f}), "
          f"ΔT nocciolo {i['dT']:.1f} K, Δρ {i['drho']:.1f} kg/m3, H {i['H']:.1f} m, pompe a {i['rpm']:.1f} rpm, "
          f"K {i['K_nom'] / 1e3:.1f} kPa alla nominale")
    for c in ver:
        v.check(*c)

    # rollio sul banco a parità di SeaCore (TP-15, 200 s, -noHomotopyOnFirstTry); il banco col trip e il rollio da 1000 s
    # (IntegralPrimaryRolling, TP-09) resta come Example ma esce dalla regressione: 1600 s simulati in 8.7 h o più
    print("IntegralPrimaryRollingDirect (±20°, 10 s, circolazione naturale dall'inizio)")
    df = run_tp(f"{PKG}.IntegralPrimaryRollingDirect")
    t = df["time"].to_numpy()
    sel = t > t[-1] - 100  # ultimi 100 s: rollio a piena ampiezza da t = 0
    a1, f1 = armonica(t[sel], df["primario.m_flow_gv[1]"].to_numpy()[sel], 10, 1)
    a2, f2 = armonica(t[sel], df["primario.m_flow_gv[2]"].to_numpy()[sel], 10, 1)
    mc = df["primario.m_flow_nocciolo"].to_numpy()[sel]
    c1, _ = armonica(t[sel], mc, 10, 1)
    c2, _ = armonica(t[sel], mc, 10, 2)
    print(f"      settori: {a1:.3f} e {a2:.3f} kg/s a 1x (fasi {f1:.0f}° e {f2:.0f}°) su {mc.mean() / 2:.1f} kg/s medi; "
          f"nocciolo: {c1:.4f} kg/s a 1x, {c2:.3f} kg/s a 2x")
    v.check("settori in controfase [gradi da 180]", abs(abs((f1 - f2 + 180) % 360 - 180) - 180), 15)
    v.check("settori con la stessa ampiezza [rel]", a1 / a2 - 1, 0.1)
    v.check("nocciolo: prima armonica cancellata (1x / 2x)", c1 / c2, 0.1)

    print("IntegralPrimaryTransients (pressurizzatore nella calotta)")
    ver, i = controlli_transitori(run_model(f"{PKG}.IntegralPrimaryTransients"))
    print(f"      massa: escursione {i['dM']:.3g} kg su {i['M0'] / 1e3:.1f} t")
    print(f"      secondario +5 K: insurge max {i['w_max']:.2f} kg/s, livello {100 * i['dl']:+.1f} cm, "
          f"pressione {i['dp'] / 1e6:+.3f} MPa, potenza {100 * i['dP']:+.1f} %")
    print(f"      riscaldatori +500 kW: dp/dt da {i['dpdt_prima']:+.0f} a {i['dpdt_dopo']:+.0f} Pa/s")
    print(f"      spray {i['w_spray']:.1f} kg/s per 20 s: pressione {i['dp_spray'] / 1e6:+.3f} MPa")
    for c in ver:
        v.check(*c)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
