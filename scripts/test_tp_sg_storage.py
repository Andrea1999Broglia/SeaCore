#!/usr/bin/env python3
"""Accumulo del secondario del modulo GV di SeaCoreTP (ThermoPower) dietro la valvola di ammissione della nave: duale di
test_sg_storage.py (finding G-15), con le stesse funzioni (prepara, fase) e gli stessi controlli dove si applicano.

Il modulo a volumi finiti di SeaCoreTP (tubi Flow1DFV2ph, parete MetalTubeFV, correlazioni di ThermoPower) scarica
attraverso la valvola ValveVap di ThermoPower (Kv 785) in una camera a 5,3 MPa, con alimento e primario costanti; la
valvola chiude da 0,9 a 0,45 a 1200 s e riapre a 2400 s.
- Conservazione (20 e 80 nodi): il vapore scambiato con l'accumulo (M_accumulo) è uguale alla variazione
  dell'inventario dei tubi entro lo 0,1 %.
- Accumulo nel modello a 80 nodi sotto 3 s di portata nominale, pressione al 63 % entro 5 s (come SeaCore).
- Confronto con SeaCore a 80 nodi (TestHelicalSteamGeneratorValveN80): salto di pressione entro il 10 % e vapore dato
  dall'accumulo entro il 25 % (correlazioni diverse: surriscaldamento e densità media dei tubi diversi, TP-D-14).
Il banco a 80 nodi si inizializza con -noHomotopyOnFirstTry (con l'omotopia resta fermo per ore).
Il modulo quasi-statico della nave (TestHelicalSteamGeneratorValveQS di SeaCore) è lo stesso nelle due librerie
(TP-D-23): il suo banco è condiviso.

Uso: python3 scripts/test_tp_sg_storage.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import sys

from sim import Verifiche, run_model
from test_tp_primary_same_bench import run_tp
from test_sg_storage import FASI, M_ALIMENTO, fase, prepara

TP = "SeaCoreTP.SteamGenerator.Examples"
SC = "SeaCore.SteamGenerator.Examples"
BANCHI = {"TestHelicalSteamGeneratorValve": "SeaCoreTP, 20 nodes", "TestHelicalSteamGeneratorValveN80": "SeaCoreTP, 80 nodes"}


def controlli(ris, ris_sc):
    """{banco: {fase: risultati}} di SeaCoreTP e il banco a 80 nodi di SeaCore."""
    ver = []
    for nome, descr in BANCHI.items():
        for f, r in ris[nome].items():
            ver.append((f"{descr}, {f}: steam from storage = -ΔM of the tubes [rel]",
                        r["steam from storage [kg]"] / -r["ΔM tubes [kg]"] - 1, 1e-3))
    fv = ris["TestHelicalSteamGeneratorValveN80"]
    ver += [("80 nodes: storage below 3 s of nominal steam flow",
             float(not max(abs(r["steam from storage [kg]"]) for r in fv.values()) / M_ALIMENTO < 3), 0),
            ("80 nodes: pressure at 63 % within 5 s", float(not max(r["t63 [s]"] for r in fv.values()) < 5), 0)]
    for f in FASI:
        a, b = fv[f], ris_sc[f]
        ver += [(f"{f}: Δp vs SeaCore 80 nodes [rel]", a["Δp [kPa]"] / b["Δp [kPa]"] - 1, 0.10),
                (f"{f}: steam from storage vs SeaCore 80 nodes [rel]",
                 a["steam from storage [kg]"] / b["steam from storage [kg]"] - 1, 0.25)]
    return ver


def main() -> int:
    v = Verifiche()
    ris = {}
    for nome, descr in BANCHI.items():
        # a 80 nodi l'inizializzazione con l'omotopia non converge in ore; senza, in pochi secondi (A-TP-NUM-08)
        df = prepara((run_tp if nome.endswith("N80") else run_model)(f"{TP}.{nome}"))
        ris[nome] = {f: fase(df, *tt) for f, tt in FASI.items()}
    ris_sc = {f: fase(prepara(run_model(f"{SC}.TestHelicalSteamGeneratorValveN80")), *tt) for f, tt in FASI.items()}
    for nome, r_b in list(ris.items()) + [("SeaCore, 80 nodes", ris_sc)]:
        print(BANCHI.get(nome, nome))
        for f, r in r_b.items():
            print(f"      {f}: p {r['p0 [MPa]']:.3f} -> {r['p end [MPa]']:.3f} MPa, t63 {r['t63 [s]']:.1f} s, dall'accumulo "
                  f"{r['steam from storage [kg]']:+.1f} kg (ΔM {r['ΔM tubes [kg]']:+.1f} kg), potenza finale "
                  f"{r['power end [MW]']:.2f} MW, surriscaldamento finale {r['superheat end [K]']:.1f} K")
    for c in controlli(ris, ris_sc):
        v.check(*c)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
