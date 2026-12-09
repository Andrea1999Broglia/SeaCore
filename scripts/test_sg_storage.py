#!/usr/bin/env python3
"""Accumulo del secondario del modulo GV once-through: modulo a volumi finiti contro quello quasi-statico della nave
(finding G-15; banco SteamGenerator.Examples.TestHelicalSteamGeneratorValve).

Il modulo scarica attraverso la valvola di ammissione della nave (Kv 785) in una camera a 5,3 MPa, con alimento e
primario costanti; la valvola chiude da 0,9 a 0,45 a 1200 s (la pressione sale di circa 0,47 MPa) e riapre a 2400 s.
- Conservazione (volumi finiti, 20 e 80 nodi): il vapore scambiato con l'accumulo, integrale di (vapore - alimento)
  calcolato dal solutore (M_accumulo), è uguale alla variazione dell'inventario dei tubi entro lo 0,1 %.
- Stati finali: il quasi-statico (20 nodi di parete) coincide con il modello a 80 nodi entro 5 kPa, 0,2 % di potenza e
  0,5 K di surriscaldamento (stessa risoluzione, G-12).
- Accumulo: nel modello a 80 nodi vale meno di 3 s di portata nominale e la pressione raggiunge il 63 % della
  variazione in meno di 5 s; il quasi-statico, senza accumulo, sovrastima il picco di pressione in chiusura e
  sottostima il minimo in apertura (è conservativo sui due limiti di pressione).

Uso: python3 scripts/test_sg_storage.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import sys

import numpy as np

from sim import Verifiche, run_model

PKG = "SeaCore.SteamGenerator.Examples"
BANCHI = {"TestHelicalSteamGeneratorValve": "finite volume, 20 nodes", "TestHelicalSteamGeneratorValveN80": "finite volume, 80 nodes",
          "TestHelicalSteamGeneratorValveQS": "quasi-static, 20 wall nodes (ship)"}
M_ALIMENTO = 39.6  # [kg/s] alimento costante del banco (Data.HelicalSteamGenerator.m_vapore)
FASI = {"closing": (1200.0, 2400.0), "opening": (2400.0, 3600.0)}


def prepara(df):
    """Il quasi-statico non ha accumulo: la portata di vapore è l'alimento (un parametro, eliminato come alias)."""
    if "m_vapore" not in df:
        df["m_vapore"] = M_ALIMENTO
    if "M_accumulo" not in df:
        df["M_accumulo"] = 0.0
    return df.drop_duplicates("time", keep="last").reset_index(drop=True)


def fase(df, t0, t1):
    """Risposta a un gradino della valvola tra t0 e t1: pressione, tempo al 63 %, estremi, vapore scambiato con l'accumulo."""
    t, p, m = df["time"].to_numpy(), df["p_vapore"].to_numpy(), df["m_vapore"].to_numpy()
    s = (t >= t0) & (t < t1)
    a = lambda c, tt: float(np.interp(tt, t, df[c].to_numpy()))  # noqa: E731
    p0, pf = a("p_vapore", t0 - 1), a("p_vapore", t1 - 1)
    rel = (p[s] - p0) / (pf - p0)
    return {"p0 [MPa]": p0 / 1e6, "p end [MPa]": pf / 1e6, "Δp [kPa]": (pf - p0) / 1e3,
            "t63 [s]": t[s][np.argmax(rel >= 0.632)] - t0,
            "p max [MPa]": p[s].max() / 1e6, "p min [MPa]": p[s].min() / 1e6,
            "steam extreme [kg/s]": m[s].min() if pf > p0 else m[s].max(),
            "steam from storage [kg]": a("M_accumulo", t1 - 1) - a("M_accumulo", t0 - 1),
            "ΔM tubes [kg]": a("gv.M_secondario", t1 - 1) - a("gv.M_secondario", t0 - 1),
            "power end [MW]": a("Q_primario", t1 - 1) / 1e6, "superheat end [K]": a("gv.surriscaldamento", t1 - 1),
            "superheat min [K]": df["gv.surriscaldamento"].to_numpy()[s].min()}


def controlli(v, ris):
    """Controlli di G-15 su {banco: {fase: risultati}} (stessi nel test e nel notebook ipwr/03_steam_generator)."""
    for nome in ("TestHelicalSteamGeneratorValve", "TestHelicalSteamGeneratorValveN80"):
        for f, r in ris[nome].items():
            v(f"{BANCHI[nome]}, {f}: steam from storage = -ΔM of the tubes [rel]",
              r["steam from storage [kg]"] / -r["ΔM tubes [kg]"] - 1, 1e-3)
    fv, qs = ris["TestHelicalSteamGeneratorValveN80"], ris["TestHelicalSteamGeneratorValveQS"]
    c, o = fv["closing"], qs["closing"]
    v("final state: quasi-static vs 80-node FV, pressure [kPa]", (o["p end [MPa]"] - c["p end [MPa]"]) * 1e3, 5)
    v("final state: quasi-static vs 80-node FV, power [rel]", o["power end [MW]"] / c["power end [MW]"] - 1, 2e-3)
    v("final state: quasi-static vs 80-node FV, superheat [K]", o["superheat end [K]"] - c["superheat end [K]"], 0.5)
    v("80-node FV: storage below 3 s of nominal steam flow",
      float(not max(abs(r["steam from storage [kg]"]) for r in fv.values()) / M_ALIMENTO < 3), 0)
    v("80-node FV: pressure at 63 % within 5 s", float(not max(r["t63 [s]"] for r in fv.values()) < 5), 0)
    v("quasi-static: pressure peak on closing above the 80-node FV", float(not o["p max [MPa]"] > c["p max [MPa]"]), 0)
    v("quasi-static: pressure minimum on opening below the 80-node FV",
      float(not qs["opening"]["p min [MPa]"] < fv["opening"]["p min [MPa]"]), 0)


def main() -> int:
    v = Verifiche()
    ris = {}
    for nome, descr in BANCHI.items():
        df = prepara(run_model(f"{PKG}.{nome}"))
        ris[nome] = {f: fase(df, *tt) for f, tt in FASI.items()}
        print(descr)
        for f, r in ris[nome].items():
            print(f"      {f}: p {r['p0 [MPa]']:.3f} -> {r['p end [MPa]']:.3f} MPa (max {r['p max [MPa]']:.3f}, min "
                  f"{r['p min [MPa]']:.3f}), t63 {r['t63 [s]']:.1f} s, vapore estremo {r['steam extreme [kg/s]']:.1f} kg/s, "
                  f"dall'accumulo {r['steam from storage [kg]']:+.1f} kg (ΔM {r['ΔM tubes [kg]']:+.1f} kg), "
                  f"surriscaldamento minimo {r['superheat min [K]']:.1f} K, finale {r['superheat end [K]']:.1f} K")
    controlli(v.check, ris)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
