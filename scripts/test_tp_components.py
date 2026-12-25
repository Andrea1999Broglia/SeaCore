#!/usr/bin/env python3
"""Componenti termoidraulici di SeaCoreTP (ThermoPower) duali dei banchi di SeaCore (obiettivo del 2026-12-23: le due
versioni identiche il più possibile tranne MSL contro ThermoPower/TANDEM). Riferimenti importati dai test di SeaCore.

- TestHeatExchanger (duale di SeaCore TestHeatExchanger): scambiatore acqua-acqua in controcorrente di ThermoPower
  (due Flow1DFV con Dittus-Boelter, MetalTubeFV, CounterCurrentFV), gradino di -30 % della portata calda. Ai due regimi:
  potenza ceduta = ricevuta, potenza = eps-NTU continuo con UA dai coefficienti dei volumi (eps_controcorrente di
  test_heat_exchanger.py, tolleranza 3 % come SeaCore), nessun incrocio delle temperature.
- TestValve (duale di SeaCore TestValve): valvole di ThermoPower con Kv. Acqua: lineare e equipercentuale (R = 50),
  m = car(x) Av sqrt(rho) sqrtReg(dp); vapore saturo a 5.5 MPa: m = Av Y sqrt(rho) sqrtReg(p xs), Y = 1 - xs/(3 Fxt),
  portata bloccata oltre x = Fxt. sqrtReg è la radice regolarizzata di ThermoPower (delta = 0.01 dpnom), la stessa del
  modello: il riferimento è esatto. ThermoPower converte Kv -> Av con 1/36000 (esatto), la MSL con 27.7e-6 (-0.28 %).
- TestShipPipeOnceThrough (duale di SeaCore TestPipeOnceThrough): tubo elicoidale once-through da liquido a vapore
  surriscaldato, ShipFlow1DFV2ph con le correlazioni di SeaCore (HeatTransfer2phSeaCore, Ito su Kfc) e con quelle di
  ThermoPower (HeatTransfer2phDB). Ai regimi (liquido a 15 s, vapore surriscaldato a fine prova): energia e massa
  esatte; in liquido attrito elicoidale / diritto = fattore di Ito [Re (D/D_spira)^2]^0.05 con la viscosità del banco
  di SeaCore (stesse condizioni d'ingresso), come test_pipe_once_through.py; crisi termica: la parete sale di oltre 20 K
  al dryout con le correlazioni di SeaCore; contro SeaCore si stampa l'attrito (omogeneo x Ito contro Friedel x Ito,
  L-TP-12) e la temperatura di uscita.

Uso: python3 scripts/test_tp_components.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model
from test_heat_exchanger import eps_controcorrente

PKG = "SeaCoreTP.ThermalHydraulics.Examples"
KV2AV = 2.7778e-5  # ThermoPower ValveBase: Av = 2.7778e-5 Kv


def sqrt_reg(x, delta):
    """ThermoPower.Functions.sqrtReg."""
    return x / np.sqrt(np.sqrt(x * x + delta * delta))


def controlli_scambiatore(df):
    """Scambiatore in controcorrente di ThermoPower: bilancio ed eps-NTU ai due regimi."""
    N, L = 20, 10.0
    o1, o2 = 4 * 0.02 / 0.015, 4 * 0.03 / 0.02
    ri = o1 / (2 * np.pi)
    re = ri + 1.5e-3
    Rw = np.log(re / ri) / (2 * np.pi * 16 * L / N)
    t = df["time"].to_numpy()
    ver, info = [], {}
    for tt, nome in ((49.9, "regime iniziale"), (149.9, "regime dopo il gradino di portata calda")):
        i = np.searchsorted(t, tt)
        Q1, Q2 = df["Q1"][i], df["Q2"][i]
        g1 = np.array([df[f"caldo.heatTransfer.gamma_vol[{k}]"][i] for k in range(1, N + 1)])
        g2 = np.array([df[f"freddo.heatTransfer.gamma_vol[{k}]"][i] for k in range(1, N + 1)])[::-1]
        UA = np.sum(1 / (1 / (g1 * o1 * L / N) + Rw + 1 / (g2 * o2 * L / N)))
        T1o, T2o = df[f"caldo.T[{N + 1}]"][i], df[f"freddo.T[{N + 1}]"][i]
        C1, C2 = Q1 / (583.15 - T1o), Q2 / (T2o - 473.15)
        Cmin, Cmax = min(C1, C2), max(C1, C2)
        Q_rif = eps_controcorrente(UA / Cmin, Cmin / Cmax) * Cmin * 110.0
        ver += [(f"{nome}: Q ceduta = Q ricevuta [rel]", Q1 / Q2 - 1, 1e-6),
                (f"{nome}: Q = eps-NTU continuo [rel]", Q1 / Q_rif - 1, 0.03),
                (f"{nome}: nessun incrocio delle temperature", float(T1o <= 473.15 or T2o >= 583.15), 0)]
        info[nome] = dict(Q=Q1, UA=UA, NTU=UA / Cmin, T1o=T1o, T2o=T2o)
    return ver, info


def controlli_valvole(df):
    """Valvole di ThermoPower contro le loro formule (Av da Kv, sqrtReg, Y, blocco sonico)."""
    x, rho = df["apertura.y"].to_numpy(), df["d_alim"].to_numpy()
    m100 = 300 * KV2AV * np.sqrt(rho) * sqrt_reg(2e5, 0.01 * 2e5)
    p = 5.5e6
    xr = df["dp_vapore"].to_numpy() / p
    xs = np.minimum(xr, 0.5)
    rif = 100 * KV2AV * (1 - xs / 1.5) * np.sqrt(df["d_vap"].to_numpy()) * sqrt_reg(p * xs, 0.01 * 0.5e6)
    m = df["vapore.w"].to_numpy()
    sel, bloc = xr > 0.01, xr > 0.5
    ver = [("lineare: m = x Av sqrt(rho dp) [rel]", np.max(np.abs(df["lineare.w"] / (x * m100) - 1)), 1e-6),
           ("equipercentuale: m = R^(x-1) Av sqrt(rho dp) [rel]",
            np.max(np.abs(df["equipercentuale.w"] / (50 ** (x - 1) * m100) - 1)), 1e-6),
           ("vapore: m = Av Y sqrt(rho p xs) [rel]", np.max(np.abs(m[sel] / rif[sel] - 1)), 1e-6),
           ("vapore: portata bloccata oltre x = Fxt [rel]", np.ptp(m[bloc]) / m[bloc].mean(), 1e-9)]
    return ver, dict(m100=m100[-1], critica=m[bloc].mean())


def controlli_once_through(df, sc):
    """Tubo once-through di ShipFlow1DFV2ph: energia, massa, Ito, dryout; df di SeaCoreTP, sc del banco SeaCore."""
    df = df.drop_duplicates("time", keep="last").reset_index(drop=True)
    t, n, w, D = df["time"].to_numpy(), 40, 0.1, 0.0132
    ver, info = [], {}
    for tt, nome in ((15.0, "liquido (15 s)"), (399.0, "vapore surriscaldato (fine)")):
        r = df.iloc[np.searchsorted(t, tt)]
        Q = r["potenza.y"]
        for tubo in ("elicoidale", "diritto", "thermopower"):
            w_out = -r[f"{tubo}.outfl.m_flow"]
            E = w_out * r[f"{tubo}.tubo.h[{n + 1}]"] - w * r[f"{tubo}.tubo.h[1]"]
            ver.append((f"{nome}, {tubo}: m (h_out - h_in) = Q [W per 190 kW]", (E - Q) / 190e3, 1e-6))
            ver.append((f"{nome}, {tubo}: portata uscente = entrante [rel]", w_out / w - 1, 1e-6))
    i, j = np.searchsorted(t, 15.0), np.searchsorted(sc["time"].to_numpy(), 15.0)
    re = w / (np.pi * D**2 / 4) * D / sc["tubo.mu[1]"][j]
    ratio = df["elicoidale.tubo.Dpfric"][i] / df["diritto.tubo.Dpfric"][i]
    ver.append(("Ito in liquido: elicoidale/diritto = [Re (D/D_spira)^2]^0.05 [rel]", ratio / (re * D**2) ** 0.05 - 1, 1e-3))
    Tw = np.array([df[f"T_parete[{k}]"].iloc[-1] for k in range(1, n + 1)])
    ver.append(("dryout (correlazioni di SeaCore): la parete sale di oltre 20 K", float(np.max(np.diff(Tw)) <= 20), 0))
    f, s = df.iloc[-1], sc.iloc[-1]
    info = dict(re=re, ratio=ratio, salto=np.max(np.diff(Tw)), dpf=f["elicoidale.tubo.Dpfric"], dpf_sc=s["dp_attrito"],
                T=f["T_out"] - 273.15, T_tp=f["T_out_tp"] - 273.15, T_sc=s["T_out"] - 273.15)
    return ver, info


def main() -> int:
    v = Verifiche()

    print("TestHeatExchanger (ThermoPower)")
    ver, info = controlli_scambiatore(run_model(f"{PKG}.TestHeatExchanger"))
    for nome, d in info.items():
        print(f"      {nome}: Q = {d['Q'] / 1e6:.2f} MW, UA = {d['UA'] / 1e3:.0f} kW/K, NTU = {d['NTU']:.2f}; uscite "
              f"{d['T1o'] - 273.15:.1f} / {d['T2o'] - 273.15:.1f} °C")
    for c in ver:
        v.check(*c)

    print("TestValve (ThermoPower)")
    ver, info = controlli_valvole(run_model(f"{PKG}.TestValve"))
    print(f"      acqua a piena apertura {info['m100']:.1f} kg/s; vapore, portata critica {info['critica']:.2f} kg/s")
    for c in ver:
        v.check(*c)

    print("TestShipPipeOnceThrough (ShipFlow1DFV2ph, correlazioni di SeaCore e di ThermoPower)")
    ver, i = controlli_once_through(run_model(f"{PKG}.TestShipPipeOnceThrough"),
                                    run_model("SeaCore.ThermalHydraulics.Examples.TestPipeOnceThrough"))
    print(f"      Ito: Re = {i['re']:.0f}, rapporto {i['ratio']:.4f}; salto della parete al dryout {i['salto']:.1f} K; attrito "
          f"{i['dpf'] / 1e3:.1f} kPa (SeaCore, Friedel: {i['dpf_sc'] / 1e3:.1f} kPa); uscita {i['T']:.2f} °C (correlazioni "
          f"ThermoPower {i['T_tp']:.2f}, SeaCore {i['T_sc']:.2f})")
    for c in ver:
        v.check(*c)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
