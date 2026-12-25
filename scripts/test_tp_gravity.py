#!/usr/bin/env python3
"""SeaCoreTP: ShipFlow1DFV, tubo ThermoPower invariato con il battente della nave in serie.

- TestShipPipeRest (nave ferma): per le tre capacità idrauliche di ThermoPower (Downstream, Middle, Upstream)
  ShipFlow1DFV coincide con Flow1DFV con H = 10 m: pressione di ingresso, entalpia di uscita e massa, anche nei
  transitori (gradino di portata a 20 s, di potenza a 60 s).
- TestShipPipeRolling (rollio 20°, beccheggio 5°, sussulto 1 m/s2; colonna chiusa fuori asse, come TestColumnRolling di
  SeaCore): battente = somma sui volumi di rho_medio·gEff(r_j)·Δr, con gEff in forma chiusa da test_gravity.py;
  confronto con il Pipe di SeaCore sulla stessa colonna.
- TestShipPipeFEM (nave ferma, MT-16): ShipFlow1DFEM coincide con Flow1DFEM con H per le tre capacità, anche con la
  portata che si inverte (rampa da +w a -w/2); il calore delle porte MSL (HeatPortsDHTNodes) arriva tutto al fluido e a
  regime con portata inversa h(ingresso) = h_in + Q/|w|.
- TestShipPipe2phRest (nave ferma, F4, MT-12, MT-13): ShipFlow1DFV2ph coincide con Flow1DFV2ph con H per le due capacità
  (Downstream, Upstream), con l'uscita che passa da bifase a vapore surriscaldato: la densità media di volume replicata
  da ThermoPower dà lo stesso battente; pressione di ingresso, entalpia di uscita, massa e battente.
- TestShipColumnStatic e TestShipColumnHeel (duali di TestColumnStatic e TestColumnHeel di SeaCore): colonne chiuse
  di ShipFlow1DFV a nave ferma, verticale e inclinata a 45° con lo stesso dislivello, e con la nave sbandata di 20°:
  dp = d g H (cos 20°), con d media dei volumi di ThermoPower, stesse tolleranze di test_gravity.py.
- TestShipPipeHeated (duale di TestPipeHeated): tubo orizzontale riscaldato, gradino di potenza 1 -> 2 MW, contro il
  DynamicPipe della MSL: m (h_out - h_in) = Q e T di uscita entro 1 mK ai due regimi, come test_gravity.py.
- TestShipPipeTwoPhase (duale di TestPipeTwoPhase): tubo verticale bifase a 5.5 MPa, rampa 1 -> 6 MW, contro il
  DynamicPipe: energia, densità omogenea e titolo ai due regimi (tolleranze di test_pipe_two_phase.py), massa nel
  transitorio; titolo nella rampa entro 0.025 (SeaCore 0.01: Flow1DFV2ph resta indietro fino a 0.020, a fine rampa
  coincide).
  TestColumnStagnant di SeaCore non ha duale: prova opzioni del Pipe di SeaCore (m_flow_small, pressioni relative)
  che ShipFlow1DFV non ha.

Uso: python3 scripts/test_tp_gravity.py
"""
import sys

import numpy as np
from scipy.integrate import cumulative_trapezoid

from sim import Verifiche, run_model
from test_gravity import G, deg, gEff_rif

PKG = "SeaCoreTP.ThermalHydraulics.Examples"
CAP = ["Downstream", "Middle", "Upstream"]
P_REF = 15.5e6
TOL = 1e-8  # Tolerance del banco a nave ferma


def controlli_colonna(df, nome, dp, fattore=1.0):
    """dp = d g H fattore, d = media sui volumi delle densità nodali di ThermoPower (N = 5)."""
    rho = df[[c for c in df.columns if c.startswith(f"{nome}.tubo.rho[")]].iloc[-1].to_numpy()
    rif = ((rho[:-1] + rho[1:]) / 2).mean() * G * 10 * fattore
    return (df[dp].iloc[-1] - rif) / rif


def controlli_riscaldato(df):
    """TestShipPipeHeated: bilancio di energia e T di uscita contro il DynamicPipe della MSL ai due regimi."""
    ver, t = [], df["time"]
    for t_reg, Q in ((9.9, 1e6), (40.0, 2e6)):
        i = (t - t_reg).abs().idxmin()
        ver += [(f"t={t_reg:g}: m(h_out - h_in) = Q [rel]", (df["Q_assorbito"][i] - Q) / Q, 1e-4),
                (f"t={t_reg:g}: T_out ShipFlow1DFV vs DynamicPipe [K]", df["T_out"][i] - df["T_out_rif"][i], 1e-3)]
    return ver, dict(dT_max=np.max(np.abs(df["T_out"] - df["T_out_rif"])))


def controlli_bifase(df):
    """Tubo bifase verticale di ShipFlow1DFV2ph contro il DynamicPipe della MSL."""
    t = df["time"].to_numpy()
    ver = []
    for tt, P in ((9.9, 1e6), (119.9, 6e6)):
        i = np.searchsorted(t, tt)
        ver += [(f"{P / 1e6:.0f} MW: m (h_out - h_in) = P [rel]", df["Q_assorbito"][i] / P - 1, 1e-6),
                (f"{P / 1e6:.0f} MW: densità di uscita = modello omogeneo [rel]",
                 df["tubo.tubo.rho[11]"][i] / df["d_omogenea"][i] - 1, 1e-4),
                (f"{P / 1e6:.0f} MW: titolo vs DynamicPipe", df["x_out"][i] - df["x_out_rif"][i], 2e-3)]
    dM = df["M_tot"].to_numpy() - df["M_tot"][0]
    integ = cumulative_trapezoid((df["w_in"] - df["w_out"]).to_numpy(), t, initial=0)
    ver += [("rampa: titolo di uscita vs DynamicPipe (max; Flow1DFV2ph in ritardo)",
             np.max(np.abs(df["x_out"] - df["x_out_rif"])), 0.025),
            ("massa: ΔM = integrale di (m_in - m_out) [rel]", np.max(np.abs(dM - integ)) / np.max(np.abs(dM)), 2e-3)]
    return ver


def main() -> int:
    v = Verifiche()

    print("TestShipPipeRest: ShipFlow1DFV = Flow1DFV con H, nave ferma")
    df = run_model(f"{PKG}.TestShipPipeRest")
    for k, cap in enumerate(CAP, start=1):
        o, n = f"originale[{k}]", f"marino[{k}]"
        dp_in = np.max(np.abs(df[f"{n}.infl.p"] - df[f"{o}.infl.p"]))
        salto = np.max(np.abs(df[f"{o}.infl.p"] - P_REF))
        dh = np.max(np.abs(df[f"{n}.outfl.h_outflow"] - df[f"{o}.outfl.h_outflow"]))
        dM = np.max(np.abs(df[f"{n}.tubo.M"] / df[f"{o}.M"] - 1))
        print(f"      {cap}: salto ingresso-uscita fino a {salto:.0f} Pa")
        # stati di pressione a 15.5 MPa risolti a Tolerance*p: tolleranza 10*Tolerance*p (~1.6 Pa)
        v.check(f"{cap}: p ingresso [Pa]", dp_in, 10 * TOL * P_REF)
        v.check(f"{cap}: h uscita [J/kg]", dh, 10 * TOL * 1.4e6)
        v.check(f"{cap}: massa [rel]", dM, 10 * TOL)

    print("TestShipPipeFEM: ShipFlow1DFEM = Flow1DFEM con H, nave ferma, con inversione della portata (MT-16)")
    df = run_model(f"{PKG}.TestShipPipeFEM")
    w_min = df["marino[1].tubo.w[1]"].min()
    print(f"      portata minima {w_min:.2f} kg/s (inversione)")
    v.check("FEM: portata inversa raggiunta, w_min = -w/2 [kg/s]", w_min + 5, 1e-6 * 10)
    fine = df.iloc[-1]
    for k, cap in enumerate(CAP, start=1):
        o, n = f"originale[{k}]", f"marino[{k}]"
        dp_in = np.max(np.abs(df[f"{n}.infl.p"] - df[f"{o}.infl.p"]))
        dh = max(np.max(np.abs(df[f"{n}.{e}.h_outflow"] - df[f"{o}.{e}.h_outflow"])) for e in ("infl", "outfl"))
        dM = np.max(np.abs(df[f"{n}.tubo.Mtot"] / df[f"{o}.Mtot"] - 1))
        v.check(f"FEM {cap}: p ingresso [Pa]", dp_in, 10 * TOL * P_REF)
        v.check(f"FEM {cap}: h alle due estremità [J/kg]", dh, 10 * TOL * 1.5e6)
        v.check(f"FEM {cap}: massa [rel]", dM, 10 * TOL)
        # calore delle porte MSL = calore al fluido (HeatPortsDHTNodes), sempre; a regime h(ingresso) = h_in + Q/|w|
        dQ = np.max(np.abs(df[f"{n}.tubo.Q"] - df[f"Q_porte[{3 + k}]"]))
        v.check(f"FEM {cap}: calore porte = calore al fluido [W]", dQ, 1e-6 * 1.5e6)
        h_rif = 1.2e6 + fine[f"Q_porte[{3 + k}]"] / abs(fine[f"{n}.tubo.w[1]"])
        v.check(f"FEM {cap}: a regime con portata inversa h = h_in + Q/|w| [J/kg]",
                abs(fine[f"{n}.infl.h_outflow"] - h_rif), 1e-4 * h_rif)

    print("TestShipPipe2phRest: ShipFlow1DFV2ph = Flow1DFV2ph con H, nave ferma, da bifase a vapore (MT-12, MT-13)")
    df = run_model(f"{PKG}.TestShipPipe2phRest")
    n2 = 11
    x_fine = df["originale[1].x[11]"].iloc[-1]
    print(f"      titolo di uscita {df['originale[1].x[11]'].iloc[0]:.3f} a regime, {x_fine:.3f} a fine prova "
          f"(h {df['originale[1].h[11]'].max() / 1e6:.2f} MJ/kg)")
    v.check("2ph: uscita in vapore surriscaldato a fine prova (titolo 1)", 1 - x_fine, 1e-12)
    for k, cap in enumerate(["Downstream", "Upstream"], start=1):
        dp_in = np.abs(df[f"originale[{k}].infl.p"] - df[f"marino[{k}].infl.p"]).max()
        dh = np.abs(df[f"originale[{k}].h[{n2}]"] - df[f"marino[{k}].tubo.h[{n2}]"]).max()
        dM = (np.abs(df[f"originale[{k}].Mtot"] - df[f"marino[{k}].tubo.Mtot"]) / df[f"originale[{k}].Mtot"]).max()
        dS = np.abs(df[f"originale[{k}].Dpstat"] - df[f"marino[{k}].Dpstat"]).max()
        v.check(f"2ph {cap}: p ingresso [Pa]", dp_in, 10 * TOL * 5.5e6)
        v.check(f"2ph {cap}: h uscita [J/kg]", dh, 10 * TOL * 4e6)
        v.check(f"2ph {cap}: massa [rel]", dM, 10 * TOL)
        v.check(f"2ph {cap}: battente = battente di ThermoPower [Pa]", dS, 10 * TOL * 5.5e6)

    print("TestShipPipeRolling: battente con la gravità efficace")
    m = dict(phiA=20 * deg, phiT=10, thA=5 * deg, thT=7, azA=1, azT=8)
    df = run_model(f"{PKG}.TestShipPipeRolling")
    ra, rb, N = np.array([5, 10, 10]), np.array([5, 10, 0]), 5
    dr = (rb - ra) / (N - 1)
    r_vol = [ra + (j + 0.5) * dr for j in range(N - 1)]
    rho = df[[f"colonna.tubo.rho[{j}]" for j in range(1, N + 1)]].to_numpy()
    rho_bar = (rho[:, :-1] + rho[:, 1:]) / 2
    t = df["time"].to_numpy()
    sel = np.where((t > 0.01) & (t < t[-1] - 0.01))[0]
    rif = np.array([sum(rho_bar[i, j] * gEff_rif(t[i], r_vol[j], **m) @ dr for j in range(N - 1)) for i in sel])
    err = np.max(np.abs(df["dp"].to_numpy()[sel] - rif))
    print(f"      battente medio {rif.mean():.4g} Pa, escursione {np.ptp(rif):.4g} Pa, errore {err:.3g} Pa")
    # come test_gravity.py: 10*Tolerance*p (~0.5 % dell'escursione)
    v.check("rollio: dp(t) = Σ rho_j gEff(r_j)·Δr [Pa]", err, 10 * 1e-6 * P_REF)
    err_sc = np.max(np.abs(df["dp"].to_numpy()[sel] - df["dpSC"].to_numpy()[sel]))
    print(f"      differenza dal Pipe di SeaCore: {err_sc:.3g} Pa")
    v.check("rollio: ShipFlow1DFV vs Pipe di SeaCore [Pa]", err_sc, 10 * 1e-6 * P_REF)
    print("TestShipColumnStatic")
    df = run_model(f"{PKG}.TestShipColumnStatic")
    for nome in ("verticale", "inclinato"):
        v.check(f"{nome}: dp = d g H [rel]", controlli_colonna(df, nome, f"dp_{nome}"), 1e-4)
    print("TestShipColumnHeel")
    df = run_model(f"{PKG}.TestShipColumnHeel")
    v.check("sbandata: dp = d g H cos(20°) [rel]", controlli_colonna(df, "colonna", "dp", np.cos(20 * deg)), 1e-4)
    print("TestShipPipeHeated")
    ver, i = controlli_riscaldato(run_model(f"{PKG}.TestShipPipeHeated"))
    for c in ver:
        v.check(*c)
    print(f"  (differenza massima nel transitorio: {i['dT_max']:.3g} K)")
    print("TestShipPipeTwoPhase")
    for c in controlli_bifase(run_model(f"{PKG}.TestShipPipeTwoPhase")):
        v.check(*c)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
