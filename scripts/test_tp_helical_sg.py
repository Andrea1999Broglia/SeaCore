#!/usr/bin/env python3
"""SeaCoreTP: modulo GV once-through elicoidale su ThermoPower.

Banco SeaCoreTP.SteamGenerator.Examples.TestHelicalSteamGenerator (correlazioni di ThermoPower: HeatTransfer2phDB,
Colebrook omogeneo) e ...SC (correlazioni di SeaCore innestate nel tubo ThermoPower: Chen, dryout, Groeneveld, fattori
elicoidali), stesso banco del modulo di SeaCore (primario in controcorrente, 560 kg/s a 310 °C, alimento a 141.7 °C,
vapore a 5.5 MPa) ma con partenza a regime e gradino di alimento -10 % a 300 s:
- regime nominale e dopo il gradino: potenza stabile, primario = secondario, vapore = alimento;
- conservazione della massa nel transitorio: M(t) - M(0) = integrale di (alimento - vapore);
- segni del gradino: surriscaldamento più alto, potenza e inventario più bassi;
- confronto code-to-code con SeaCore.SteamGenerator.Examples.TestHelicalSteamGenerator (20 nodi, regime a 1199 s,
  dopo il gradino a fine prova): con le correlazioni di SeaCore potenza entro l'1 % e surriscaldamento entro 3 K; con
  quelle di ThermoPower lo scarto si stampa e si controlla solo che il punto resti plausibile (potenza entro il 3 %).
- Convergenza di griglia a 10, 20, 40, 80, 160 nodi (TestHelicalSteamGenerator[SC]N*; 160 nodi duali di quella di SeaCore,
  inizializzati con -noHomotopyOnFirstTry), ordine e limite di Richardson sulle
  ultime tre griglie: con le correlazioni di SeaCore surriscaldamento crescente con i nodi e ogni griglia entro 3 K e
  l'1 % dalla serie a volumi finiti di SeaCore (G-12); con quelle di ThermoPower la griglia converge già a 20 nodi, non
  in modo monotono (10 nodi più alto), e si controlla la convergenza (80 - 40 nodi entro 0.5 K, 40 - 20 entro 1 K).
- IntegralPrimaryWithSG[SC] (primario di F3 con i due moduli, Dittus-Boelter sul mantello, barre ferme): P_reattore +
  P_pompe = Q_GV = potenza del vapore, moduli simmetrici, regime fermo, pressurizzatore a 15.5 MPa; temperature del
  nocciolo contro SeaCore.SteamGenerator.Examples.IntegralPrimaryWithSG (entro 1 K con le correlazioni di SeaCore).

Uso: python3 scripts/test_tp_helical_sg.py
"""
import sys

import numpy as np
from scipy.integrate import cumulative_trapezoid

from sim import Verifiche, run_model
from test_tp_primary_same_bench import run_tp
from test_helical_steam_generator import richardson

PKG = "SeaCoreTP.SteamGenerator.Examples"
RIF = "SeaCore.SteamGenerator.Examples.TestHelicalSteamGenerator"
T_GRADINO, T_GRADINO_RIF = 300.0, 1200.0
M_VAPORE = 39.6
NODI = [10, 20, 40, 80, 160]


def a(df, nome, tt):
    return float(np.interp(tt, df["time"].to_numpy(), df[nome].to_numpy()))


def punto(df, t0, t1):
    """Regime prima del gradino (t0) e a fine prova (t1)."""
    return {"Q0": a(df, "Q_primario", t0), "sh0": a(df, "gv.surriscaldamento", t0), "M0": a(df, "gv.M_secondario", t0),
            "Tp0": a(df, "T_primario_out", t0), "p0": a(df, "gv.port_alimento.p", t0),
            "Q1": a(df, "Q_primario", t1), "sh1": a(df, "gv.surriscaldamento", t1), "M1": a(df, "gv.M_secondario", t1)}


def controlli_modulo(df, r, tol_q, tol_sh):
    """Banco del modulo (TP-11): regimi, massa, segni del gradino di alimento -10 % e confronto con SeaCore (r = punto()
    del riferimento); tol_sh None: surriscaldamento non confrontato (correlazioni di ThermoPower)."""
    t = df["time"].to_numpy()
    ver = []
    for nome, t1, m in [("nominale", T_GRADINO - 1, M_VAPORE), ("alimento -10 %", t[-1], 0.9 * M_VAPORE)]:
        q1 = a(df, "Q_primario", t1)
        ver += [(f"regime {nome}: potenza stabile negli ultimi 100 s [rel]", q1 / a(df, "Q_primario", t1 - 100) - 1, 1e-5),
                (f"regime {nome}: primario = secondario [rel]", a(df, "Q_secondario", t1) / q1 - 1, 1e-5),
                (f"regime {nome}: vapore = alimento [rel]", a(df, "gv.m_vapore_uscita", t1) / m - 1, 1e-6)]
    ingresso = df["portata.y"].to_numpy()  # dal CSV, con le due righe dell'evento a 300 s
    bilancio = cumulative_trapezoid(ingresso - df["gv.m_vapore_uscita"].to_numpy(), t, initial=0)
    dM = df["gv.M_secondario"].to_numpy() - df["gv.M_secondario"].iloc[0]
    err = np.abs(dM - bilancio).max()
    p = punto(df, T_GRADINO - 1, t[-1] - 1)
    ver += [("massa: M(t) - M(0) = integrale di (alimento - vapore) [rel]", err / p["M0"], 2e-4),
            ("gradino -10 %: surriscaldamento in salita", float(p["sh1"] <= p["sh0"]), 0),
            ("gradino -10 %: potenza in calo", float(p["Q1"] >= p["Q0"]), 0),
            ("gradino -10 %: inventario in calo", float(p["M1"] >= p["M0"]), 0),
            ("vs SeaCore: potenza a regime [rel]", p["Q0"] / r["Q0"] - 1, tol_q),
            ("vs SeaCore: potenza dopo il gradino [rel]", p["Q1"] / r["Q1"] - 1, tol_q)]
    if tol_sh is not None:
        ver += [("vs SeaCore: surriscaldamento a regime [K]", p["sh0"] - r["sh0"], tol_sh),
                ("vs SeaCore: surriscaldamento dopo il gradino [K]", p["sh1"] - r["sh1"], tol_sh)]
    return ver, dict(p, err_massa=err)


def controlli_griglia(righe, sc, tol):
    """Convergenza di griglia (TP-12): righe e sc = {nodi: punto()} di SeaCoreTP e SeaCore; tol None: correlazioni di
    ThermoPower (si controlla la convergenza invece della crescita e del confronto con SeaCore)."""
    sh = [righe[n]["sh0"] for n in NODI]
    s20, s40, s80, s160 = (righe[n]["sh0"] for n in (20, 40, 80, 160))
    d1, d2 = s40 - s20, s80 - s40
    rich = richardson([s20, s40, s80]) if d1 * d2 > 0 else None  # Richardson solo con differenze dello stesso segno
    if tol is not None:
        # correlazioni di SeaCore: come in SeaCore (G-12), la diffusione numerica dei volumi upwind abbassa il
        # surriscaldamento sulle griglie grossolane
        ver = [("surriscaldamento crescente con i nodi", float(not np.all(np.diff(sh) > 0)), 0)]
        for n in NODI:
            ver += [(f"{n} nodi vs SeaCore: surriscaldamento [K]", righe[n]["sh0"] - sc[n]["sh0"], tol),
                    (f"{n} nodi vs SeaCore: potenza [rel]", righe[n]["Q0"] / sc[n]["Q0"] - 1, 0.01)]
    else:
        # correlazioni di ThermoPower: coefficiente bifase costante fino al vapore, senza dryout; la griglia converge
        # già a 20 nodi e non in modo monotono (a 10 nodi il surriscaldamento è più alto), quindi si controlla la
        # convergenza invece della crescita
        ver = [("convergenza, 160 - 80 nodi [K]", s160 - s80, 0.25), ("convergenza, 80 - 40 nodi [K]", s80 - s40, 0.5),
               ("convergenza, 40 - 20 nodi [K]", s40 - s20, 1.0)]
    return ver, dict(sh=sh, q=[righe[n]["Q0"] for n in NODI], sh_sc=[sc[n]["sh0"] for n in NODI], richardson=rich,
                     d1=d1, d2=d2)


def controlli_primario_gv(df, rp, tol_T):
    """Primario integrale con i due moduli (TP-13); rp = ultima riga di SeaCore IntegralPrimaryWithSG."""
    f = df.iloc[-1]
    P, W = f["primario.P_termica"], f["primario.W_pompe"]
    Q = f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]
    sel = df["time"] > df["time"].iloc[-1] - 100
    dTi = f["primario.nocciolo.T_ingresso"] - rp["primario.nocciolo.T_ingresso"]
    dTu = f["primario.nocciolo.T_uscita"] - rp["primario.nocciolo.T_uscita"]
    ver = [("P_reattore + P_pompe = Q_GV [rel]", (P + W) / Q - 1, 1e-5),
           ("Q_GV = potenza del vapore [rel]", (f["Q_vapore[1]"] + f["Q_vapore[2]"]) / Q - 1, 1e-5),
           ("moduli simmetrici [rel]", f["Q_vapore[1]"] / f["Q_vapore[2]"] - 1, 1e-6),
           ("regime: potenza ferma negli ultimi 100 s [rel]", np.ptp(df["primario.P_termica"][sel]) / P, 1e-5),
           ("pressurizzatore alla pressione nominale [Pa]", f["primario.p_prz"] - 15.5e6, 0.05e6)]
    if tol_T is not None:
        ver += [("vs SeaCore: T ingresso nocciolo [K]", dTi, tol_T), ("vs SeaCore: T uscita nocciolo [K]", dTu, tol_T)]
    info = dict(T_in=f["primario.nocciolo.T_ingresso"] - 273.15, T_out=f["primario.nocciolo.T_uscita"] - 273.15,
                dTi=dTi, dTu=dTu, P=P, W=W, sh=f["gv[1].surriscaldamento"])
    return ver, info


def main() -> int:
    v = Verifiche()
    rif = run_model(RIF)
    r = punto(rif, T_GRADINO_RIF - 1, rif["time"].iloc[-1] - 1)
    print(f"SeaCore (riferimento, 20 nodi): {r['Q0'] / 1e6:.2f} MW, {r['sh0']:.1f} K, primario in uscita "
          f"{r['Tp0'] - 273.15:.2f} °C, Δp {(r['p0'] - 5.5e6) / 1e3:.0f} kPa, {r['M0']:.0f} kg; dopo il gradino "
          f"{r['Q1'] / 1e6:.2f} MW, {r['sh1']:.1f} K")

    for modello, etichetta, tol_q, tol_sh in [("TestHelicalSteamGeneratorSC", "correlazioni di SeaCore", 0.01, 3.0),
                                             ("TestHelicalSteamGenerator", "correlazioni di ThermoPower", 0.03, None)]:
        print(f"{modello} ({etichetta})")
        ver, p = controlli_modulo(run_model(f"{PKG}.{modello}"), r, tol_q, tol_sh)
        print(f"      {p['Q0'] / 1e6:.2f} MW, {p['sh0']:.1f} K, primario in uscita {p['Tp0'] - 273.15:.2f} °C, Δp "
              f"{(p['p0'] - 5.5e6) / 1e3:.0f} kPa, {p['M0']:.0f} kg; dopo il gradino {p['Q1'] / 1e6:.2f} MW, "
              f"{p['sh1']:.1f} K, {p['M1']:.0f} kg; massa: scarto massimo dal bilancio {p['err_massa']:.3g} kg")
        if tol_sh is None:
            print(f"      scarto da SeaCore: surriscaldamento {p['sh0'] - r['sh0']:+.1f} K a regime, "
                  f"{p['sh1'] - r['sh1']:+.1f} K dopo il gradino (scambio bifase a coefficiente costante)")
        for c in ver:
            v.check(*c)

    # convergenza di griglia: 10, 20, 40, 80 nodi, contro la serie a volumi finiti di SeaCore (G-12)
    print("Convergenza di griglia (regime a 299 s; SeaCore G-12 a 1199 s)")
    rif_griglia = {n: run_model(f"{RIF}N{n}" if n != 20 else RIF) for n in NODI}
    sc = {n: punto(d, T_GRADINO_RIF - 1, d["time"].iloc[-1] - 1) for n, d in rif_griglia.items()}
    for suff, etichetta, tol in [("SC", "correlazioni di SeaCore", 3.0), ("", "correlazioni di ThermoPower", None)]:
        # a 160 nodi l'inizializzazione con l'omotopia non converge in ore, a 80 con le correlazioni ThermoPower prende
        # oltre 2 ore (contro 11 minuti in tutto, stessi risultati entro 1e-10): -noHomotopyOnFirstTry (A-TP-NUM-08)
        righe = {n: punto((run_tp if n == 160 or (n == 80 and not suff) else run_model)(f"{PKG}.TestHelicalSteamGenerator{suff}"
                                                               + (f"N{n}" if n != 20 else "")),
                          T_GRADINO - 1, T_GRADINO - 1) for n in NODI}
        ver, i = controlli_griglia(righe, sc, tol)
        rich = (f"ordine {i['richardson'][0]:.2f}, limite {i['richardson'][1]:.1f} K" if i["richardson"] is not None
                else f"non applicabile (differenze {i['d1']:+.2g} e {i['d2']:+.2g} K)")
        print(f"      {etichetta}: surriscaldamento " + ", ".join(f"{x:.1f}" for x in i["sh"]) + " K; potenza "
              + ", ".join(f"{x / 1e6:.2f}" for x in i["q"]) + f" MW; Richardson 20/40/80: {rich} "
              f"(SeaCore " + ", ".join(f"{x:.1f}" for x in i["sh_sc"]) + " K)")
        for nome, err, tl in ver:
            v.check(f"griglia ({etichetta}) {nome}" if "nodi vs" in nome else f"griglia ({etichetta}): {nome}", err, tl)

    # primario integrale con i due moduli (regime a piena potenza, barre ferme)
    rp = run_model("SeaCore.SteamGenerator.Examples.IntegralPrimaryWithSG").iloc[-1]
    print(f"SeaCore IntegralPrimaryWithSG: nocciolo {rp['primario.nocciolo.T_ingresso'] - 273.15:.2f} -> "
          f"{rp['primario.nocciolo.T_uscita'] - 273.15:.2f} °C, {rp['primario.P_termica'] / 1e6:.2f} MW, "
          f"surriscaldamento {rp['gv[1].surriscaldamento']:.1f} K")
    for modello, etichetta, tol_T in [("IntegralPrimaryWithSGSC", "correlazioni di SeaCore", 1.0),
                                     ("IntegralPrimaryWithSG", "correlazioni di ThermoPower", None)]:
        print(f"{modello} ({etichetta})")
        ver, i = controlli_primario_gv(run_model(f"{PKG}.{modello}"), rp, tol_T)
        print(f"      nocciolo {i['T_in']:.2f} -> {i['T_out']:.2f} °C ({i['dTi']:+.2f} / {i['dTu']:+.2f} K da SeaCore), "
              f"{i['P'] / 1e6:.2f} MW, pompe {i['W'] / 1e3:.0f} kW, surriscaldamento {i['sh']:.1f} K")
        for c in ver:
            v.check(*c)
    return v.esito()

if __name__ == "__main__":
    sys.exit(main())
