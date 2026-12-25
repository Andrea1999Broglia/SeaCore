#!/usr/bin/env python3
"""SeaCoreTP: secondario di un turbogeneratore su ThermoPower, contro SeaCore.

- TestTurbine: SteamTurbineStodola di ThermoPower intatta (TP-D-16: rendimento isentropico costante, tarato al
  rendimento di SeaCore nel punto nominale; eta_mech = 1) contro SeaCore.Secondary.Examples.TestTurbine (Stodola +
  Baumann). Portata: stessa ellisse di Stodola, uguale entro 1e-3 dove il salto di pressione supera il 10 % del
  nominale (vicino a Δp = 0 le due librerie regolarizzano la radice in modo diverso: sqrtReg di ThermoPower). Potenza: uguale entro lo 0,3 %
  nel punto nominale (scarico a 0.5 MPa); fuori progetto lo scarto dovuto a Baumann si stampa (L-TP-14).
- SteamCycle (linea della turbina e alimento su ThermoPower, pompe, tubi del
  preriscaldatore e serbatoi bifase di SeaCore, TP-D-13, TP-D-17, TP-D-18):
  gli stessi controlli di test_steam_cycle.py (massa, energia, rendimento 28-34 %, alimento a 140 °C, titolo allo
  scarico, legge del cono) e il confronto con SeaCore.Secondary.Examples.SteamCycle: vapore entro l'1 %, potenza e
  rendimento entro il 2 % (rendimento costante della turbina, TP-D-16), alimento entro 2 K.
- TestFeedwaterSystem (duale di SeaCore TestFeedwaterSystem, che non ha controlli oltre al regime raggiunto): alimento
  di SeaCoreTP con contorni imposti e orifizi ValveVap di ThermoPower sugli spillamenti. A fine prova: alimento =
  richiesta, massa entrante = uscente, alimento a circa 140 °C; contro SeaCore (banco di 100 s): temperatura entro 2 K,
  potenza delle pompe entro il 2 %.

Uso: python3 scripts/test_tp_secondary.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import sys

import numpy as np

from sim import Verifiche, run_model

SC = "SeaCore.Secondary.Examples"
TP = "SeaCoreTP.Secondary.Examples"
P_NOM, P_OUT_NOM = 5.4e6, 0.5e6
T_NOMINALE = (5.39e6 - P_OUT_NOM) / (5.39e6 - 0.2e6) * 10  # caso 1: istante in cui lo scarico passa da 0.5 MPa


def controlli_turbina(sc, tp):
    """TestTurbine (TP-16): SteamTurbineStodola di ThermoPower contro StodolaTurbine di SeaCore."""
    t = sc["time"].to_numpy()
    ver, dW = [], {}
    for k in (1, 2):
        ms, Ws = sc[f"ap{k}.m_flow"].to_numpy(), sc[f"ap{k}.W"].to_numpy()
        mt, Wt = np.interp(t, tp["time"], tp[f"ap{k}.w"]), np.interp(t, tp["time"], tp[f"ap{k}.Pm"])
        nome_in = f"ammissione{k}.ports[1].p"
        p_in = sc[nome_in].to_numpy() if nome_in in sc else np.full(len(t), P_NOM)  # caso 1: costante, non nel CSV
        p_out = sc[f"scarico{k}.ports[1].p"].to_numpy()
        sel = (p_in - p_out) > 0.1 * (P_NOM - P_OUT_NOM)
        # sqrtReg di ThermoPower (δ = 0.01 su 1 - (p_out/p_in)^2) vale da sola circa 3e-4 a Δp del 10 %
        ver.append((f"caso {k}: portata come SeaCore (Δp > 10 % del nominale) [rel]", np.max(np.abs(mt[sel] / ms[sel] - 1)), 1e-3))
        dW[k] = Wt[sel] / Ws[sel] - 1
    i = np.argmin(np.abs(t - T_NOMINALE))
    Wn_s, Wn_t = sc["ap1.W"].iloc[i], np.interp(t[i], tp["time"], tp["ap1.Pm"])
    ver.append(("punto nominale: potenza come SeaCore [rel]", Wn_t / Wn_s - 1, 3e-3))
    return ver, dict(dW=dW, t_nom=t[i], W_sc=Wn_s, W_tp=Wn_t)


def controlli_ciclo(sc, tp):
    """SteamCycle (TP-18): controlli di test_steam_cycle.py a 599 e 1199 s, confronto con SeaCore e gradino di
    apertura 90 -> 70 % (legge del cono del corpo AP). Verifiche e valori per istante."""
    ver, info, righe = [], {}, {}
    for tt in (599.0, 1199.0):
        f = tp.iloc[np.searchsorted(tp["time"].to_numpy(), tt)]
        g = sc.iloc[np.searchsorted(sc["time"].to_numpy(), tt)]
        righe[tt] = f
        ingresso = f["Q_ciclo"] + f["alimento.W_pompe"]
        uscita = f["linea.W"] + f["linea.mare.Q"]
        T_alim = f["alimento.tubiPreriscaldatore.medium[5].T"] - 273.15
        dT = T_alim - (g["alimento.tubiPreriscaldatore.medium[5].T"] - 273.15)
        ver += [(f"{tt:.0f} s: alimento = vapore [rel]", f["alimento.valvolaAlimento.w"] / f["linea.m_vapore"] - 1, 1e-4),
                (f"{tt:.0f} s: energia: vapore - alimento + pompe = turbina + mare [rel]", ingresso / uscita - 1, 2e-3),
                (f"{tt:.0f} s: rendimento netto tra 28 e 34 %", float(not 0.28 < f["rendimento"] < 0.34), 0),
                (f"{tt:.0f} s: alimento a circa 140 °C [K]", T_alim - 140, 5),
                (f"{tt:.0f} s: titolo allo scarico BP > 0.85", float(f["linea.x_scarico"] <= 0.85), 0)]
        confronti = {}
        for nome, a, b, tol in (("vapore", "linea.m_vapore", "linea.m_vapore", 0.01),
                                ("potenza della turbina", "linea.W", "linea.W", 0.02),
                                ("rendimento netto", "rendimento", "rendimento", 0.02)):
            confronti[nome] = (f[b], g[a])
            ver.append((f"{tt:.0f} s: vs SeaCore: {nome} [rel]", f[b] / g[a] - 1, tol))
        ver.append((f"{tt:.0f} s: vs SeaCore: temperatura dell'alimento [K]", dT, 2.0))
        info[tt] = dict(confronti=confronti, T_alim=T_alim, dT=dT, p_cond=f["linea.condensatore.medium.p"],
                        p_cond_sc=g["linea.condensatore.medium.p"], x=f["linea.x_scarico"], x_sc=g["linea.bp2.x_out"])
    a, b = righe[599.0], righe[1199.0]
    r_m = b["linea.ap.w"] / a["linea.ap.w"]
    r_p = b["linea.cassa.collettore.p"] / a["linea.cassa.collettore.p"]
    ver.append(("pressione nella cassa proporzionale alla portata [rel]", r_p / r_m - 1, 0.01))
    info["cono"] = dict(r_m=r_m, r_p=r_p)
    return ver, info


def controlli_alimento(sc, tp):
    """TestFeedwaterSystem di SeaCoreTP a fine prova, e contro SeaCore."""
    f, s = tp.iloc[-1], sc.iloc[-1]
    T_tp = f["alimento.tubiPreriscaldatore.medium[5].T"]
    T_sc = s["alimento.tubiPreriscaldatore.medium[5].T"]
    ver = [("alimento = richiesta (42 kg/s) [rel]", f["w_alimento"] / 42 - 1, 1e-5),
           ("massa entrante = uscente [rel]", f["w_entrate"] / f["w_alimento"] - 1, 1e-3),
           ("alimento a circa 140 °C [K]", T_tp - 273.15 - 140, 5),
           ("vs SeaCore: temperatura dell'alimento [K]", T_tp - T_sc, 2),
           ("vs SeaCore: potenza delle pompe [rel]", f["alimento.W_pompe"] / s["alimento.W_pompe"] - 1, 0.02)]
    return ver, dict(T=T_tp - 273.15, T_sc=T_sc - 273.15, W=f["alimento.W_pompe"], W_sc=s["alimento.W_pompe"],
                     dea=f["alimento.port_spillamento_dea.m_flow"], pre=f["alimento.port_spillamento_pre.m_flow"])


def main() -> int:
    v = Verifiche()

    print("TestTurbine: SteamTurbineStodola di ThermoPower contro StodolaTurbine di SeaCore")
    ver, i = controlli_turbina(run_model(f"{SC}.TestTurbine"), run_model(f"{TP}.TestTurbine"))
    for k, dW in i["dW"].items():
        print(f"      caso {k}: potenza, scarto da SeaCore fra {100 * dW.min():+.1f} % e {100 * dW.max():+.1f} % "
              f"(rendimento costante contro Baumann)")
    print(f"      punto nominale (scarico a 0.5 MPa, t = {i['t_nom']:.2f} s): SeaCore {i['W_sc'] / 1e6:.3f} MW, "
          f"ThermoPower {i['W_tp'] / 1e6:.3f} MW")
    for c in ver:
        v.check(*c)

    print("SteamCycle: ciclo di un TG, stessi controlli di test_steam_cycle.py e confronto con SeaCore")
    ver, info = controlli_ciclo(run_model(f"{SC}.SteamCycle"), run_model(f"{TP}.SteamCycle"))
    for tt in (599.0, 1199.0):
        i = info[tt]
        print(f"   a {tt:.0f} s")
        for nome, (x_tp, x_sc) in i["confronti"].items():
            print(f"      {nome}: SeaCoreTP {x_tp:.5g}, SeaCore {x_sc:.5g} ({100 * (x_tp / x_sc - 1):+.2f} %)")
        print(f"      alimento {i['T_alim']:.1f} °C ({i['dT']:+.2f} K da SeaCore), condensatore "
              f"{i['p_cond'] / 1e3:.2f} kPa (SeaCore {i['p_cond_sc'] / 1e3:.2f}), "
              f"titolo allo scarico {i['x']:.3f} (SeaCore {i['x_sc']:.3f})")
    print("   gradino di apertura 90 -> 70 % (legge del cono del corpo AP)")
    print(f"      portata x{info['cono']['r_m']:.4f}, pressione nella cassa x{info['cono']['r_p']:.4f}")
    for c in ver:
        v.check(*c)
    print("TestFeedwaterSystem")
    ver, i = controlli_alimento(run_model(f"{SC}.TestFeedwaterSystem"), run_model(f"{TP}.TestFeedwaterSystem"))
    print(f"      alimento {i['T']:.2f} °C (SeaCore {i['T_sc']:.2f}), pompe {i['W'] / 1e3:.1f} kW (SeaCore "
          f"{i['W_sc'] / 1e3:.1f}), spillamenti {i['dea']:.2f} + {i['pre']:.2f} kg/s")
    for c in ver:
        v.check(*c)
    return v.esito()

if __name__ == "__main__":
    sys.exit(main())
