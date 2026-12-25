#!/usr/bin/env python3
"""SeaCoreTP: attrito del tubo bifase di ThermoPower contro gli esperimenti SIET.

Banco SeaCoreTP.ThermalHydraulics.Examples.BenchmarkSIETFriction: l'attrito di ThermoPower 3.2 Water.Flow1DFV2ph usato nel
modulo GV di F4 (FFtype = Colebrook: fattore di Fanning f_colebrook_2ph con la viscosità omogenea per il volume specifico
omogeneo, correzione Kfc) valutato con le funzioni di ThermoPower nella geometria del tubo elicoidale SIET, alle stesse
condizioni del banco di SeaCore (scripts/test_benchmark_siet.py, REF-41, V-19). Due varianti, come i due moduli:
- default (HelicalSteamGenerator): Kfc = 1, tubo diritto;
- SC (HelicalSteamGeneratorSC): Kfc = fattore di Ito al Reynolds del solo liquido, costante (A-TP-SG-03).
Controlli:
- la formula del banco è quella del tubo: dpf = 2 Cf G^2 l/(rho_bar D) nei volumi del modulo GV a regime (a meno della
  regolarizzazione squareReg di ThermoPower);
- monofase turbolento (Re > 5000): variante SC entro il 10 % in media come SeaCore; il default (senza fattore d'elica)
  sottostima;
- vapore (x = 1): variante SC entro il 10 %; il default sottostima oltre il 10 %;
- bifase nel campo del modulo GV (G >= 400 kg/m2s, x 0.3-0.8): l'attrito omogeneo di ThermoPower sottostima in modo
  sistematico, più di Friedel x Ito e di Colombo di SeaCore (limitazione L-TP-12).
Il dryout non si confronta: HeatTransfer2phDB non ha crisi termica (coefficiente costante fino al vapore), la variante
SC usa il titolo di dryout di SeaCore, già confrontato in test_benchmark_siet.py.

Uso: python3 scripts/test_tp_benchmark_siet.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import sys

import numpy as np
import pandas as pd

import test_benchmark_siet as siet
from sim import Verifiche, run_model

MOD = "SeaCoreTP.ThermalHydraulics.Examples.BenchmarkSIETFriction"
GV = "SeaCoreTP.SteamGenerator.Examples.TestHelicalSteamGenerator"
D_GV, L_GV, N_GV, NT_GV = 0.0132, 52.0, 20, 420  # SeaCore.SteamGenerator.Data.HelicalSteamGenerator, 20 volumi
VARIANTI = {"dpdz_tp": "ThermoPower (Kfc = 1)", "dpdz_tp_ito": "ThermoPower x Ito (variante SC)"}


def coerenza_tubo() -> float:
    """Scarto massimo fra dpf del tubo del modulo GV a regime (299 s) e 2 Cf G^2 l/(rho_bar D)."""
    run_model(GV)  # riuso o simulazione: il CSV in build/ è aggiornato
    cols = pd.read_csv(siet.ROOT / "build" / f"{GV}_res.csv", nrows=0).columns
    usa = ["time", "gv.tubi.infl.m_flow"] + [c for c in cols if c.split("[")[0] in
                                             ("gv.tubi.tubo.dpf", "gv.tubi.tubo.Cf", "gv.tubi.rhobar")]
    r = pd.read_csv(siet.ROOT / "build" / f"{GV}_res.csv", usecols=usa)
    r = r.iloc[(r.time - 299).abs().argmin()]
    G = r["gv.tubi.infl.m_flow"]/NT_GV/(np.pi*D_GV**2/4)
    rapporti = [r[f"gv.tubi.tubo.dpf[{j}]"]/(2*r[f"gv.tubi.tubo.Cf[{j}]"]*G**2*(L_GV/N_GV)/(r[f"gv.tubi.rhobar[{j}]"]*D_GV))
                for j in range(1, N_GV + 1)]
    return float(np.max(np.abs(np.array(rapporti) - 1)))


def confronto_monofase(m):
    """Monofase turbolento (Re > 5000), TP-14: verifiche e tabella con gli scarti di ThermoPower e ThermoPower x Ito."""
    mf = siet.leggi("siet_attrito_monofase.csv")
    mf = mf[mf.Re > 5000].copy()
    for col in ("f_1f", "f_1f_ito"):
        mf["e_" + col] = np.interp(mf.Re, m["Re_1f"], m[col])/mf.fD - 1
    ver = [("monofase, variante SC: scarto medio [rel]", mf.e_f_1f_ito.abs().mean(), 0.10),
           ("monofase, default: sottostima senza fattore d'elica", float(mf.e_f_1f.mean() >= 0), 0)]
    return ver, mf


def confronto_bifase(m, sc):
    """Bifase adiabatico, TP-14: m = banco SeaCoreTP, sc = siet.bifase() di SeaCore (Friedel x Ito, Colombo).
    Verifiche, tabella dei punti con gli scarti e campo del modulo GV (G >= 400, x 0.3-0.8)."""
    d = siet.leggi("siet_attrito_bifase.csv")
    t = m["time"].to_numpy()
    for col in VARIANTI:
        d[col] = [np.interp(r.x, t, m[f"{col}[{siet.COMBO[(r.G_kg_m2s, r.p_bar)]}]"])/1e3 for r in d.itertuples()]
        d["e_" + col] = d[col]/d.dpdz_media_kPa_m - 1
    d["e_friedel"], d["e_colombo"] = sc.err.to_numpy(), sc.err_colombo.to_numpy()
    vap = d[d.x >= 0.999]
    bf = d[d.x < 0.999]
    campo = bf[(bf.G_kg_m2s >= 400) & (bf.x > 0.3) & (bf.x < 0.8)]
    ver = [("vapore (x = 1), variante SC: entro il 10 % [rel]", vap.e_dpdz_tp_ito.abs().max(), 0.10),
           ("vapore (x = 1), default: sottostima oltre il 10 %", float(vap.e_dpdz_tp.max() > -0.10), 0)]
    for c in VARIANTI:
        ver += [(f"campo del modulo, {VARIANTI[c]}: sottostima sistematica oltre il 30 % (L-TP-12)",
                 float(campo["e_" + c].mean() > -0.30), 0),
                (f"campo del modulo, {VARIANTI[c]}: scarto maggiore di Friedel x Ito di SeaCore",
                 float(campo["e_" + c].abs().mean() <= campo.e_friedel.abs().mean()), 0)]
    return ver, d, campo


def main() -> int:
    v = Verifiche()
    m = run_model(MOD)
    sc = siet.bifase(run_model(siet.MOD))  # SeaCore: Friedel x Ito (err), Colombo (err_colombo)

    print("Formula del banco contro il tubo Flow1DFV2ph del modulo GV")
    v.check("dpf = 2 Cf G^2 l/(rho_bar D) in tutti i volumi (squareReg di ThermoPower) [rel]", coerenza_tubo(), 1e-3)

    print("Monofase turbolento (Re > 5000)")
    ver, mf = confronto_monofase(m)
    for col, nome in (("f_1f", "ThermoPower (Colebrook, tubo diritto)"), ("f_1f_ito", "ThermoPower x Ito")):
        e = mf["e_" + col]
        print(f"      {nome}: scarto medio {100*e.abs().mean():.1f} %, con segno {100*e.mean():+.1f} %, "
              f"massimo {100*e.abs().max():.1f} %")
    for c in ver:
        v.check(*c)

    print("Bifase adiabatico")
    ver, d, campo = confronto_bifase(m, sc)
    for G, g in d.groupby("G_kg_m2s"):
        print(f"      G = {G:.0f}: " + "; ".join(f"{VARIANTI[c]} {100*g['e_' + c].abs().mean():.1f} % "
                                                 f"({100*g['e_' + c].mean():+.1f} %)" for c in VARIANTI))
    vap = d[d.x >= 0.999]
    print("      vapore (x = 1): " + "; ".join(f"{VARIANTI[c]} " + ", ".join(f"{100*e:+.1f} %" for e in vap["e_" + c])
                                             for c in VARIANTI))
    print(f"      campo del modulo GV (G >= 400, x 0.3-0.8, {len(campo)} punti), scarto medio (con segno):")
    for c, nome in [(c, VARIANTI[c]) for c in VARIANTI] + [("friedel", "SeaCore Friedel x Ito"), ("colombo", "SeaCore Colombo")]:
        print(f"        {nome}: {100*campo['e_' + c].abs().mean():.1f} % ({100*campo['e_' + c].mean():+.1f} %)")
    for c in ver:
        v.check(*c)
    return v.esito()

if __name__ == "__main__":
    sys.exit(main())
