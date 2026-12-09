#!/usr/bin/env python3
"""Profilo di regime del modulo GV once-through (G-07) per inizializzare i modelli accoppiati al reattore.

Legge TestHelicalSteamGenerator a 1199 s, prima del gradino di alimento (gruppo ipwr/03_steam_generator, simulato se
manca; nel repository pubblico, che non ha quel gruppo, simula il banco), e stampa gli array h_tubi_regime e T_parete_regime da copiare in
src/SeaCore/SteamGenerator/Data/HelicalSteamGenerator.mo (20 nodi, dal basso). Va rilanciato se cambia
il modulo GV o il suo punto di progetto.

Uso: python3 scripts/profilo_regime_gv.py
"""
import numpy as np

import risultati
import sim

N = 20
if "ipwr/03_steam_generator" in risultati.GRUPPI:
    df = risultati.carica("ipwr/03_steam_generator", "TestHelicalSteamGenerator")
else:  # repository pubblico, senza il gruppo di dati del notebook: simula il banco (SIM_RIUSA=1 riusa build/)
    df = sim.run_model(f"{risultati.PN}.SteamGenerator.Examples.TestHelicalSteamGenerator")
i = np.searchsorted(df["time"].to_numpy(), 1199.0)
f = df.iloc[i]
h = [f[f"gv.tubi.medium[{k}].h"] for k in range(1, N + 1)]
T = [f[f"gv.parete.T[{k}]"] for k in range(1, N + 1)]
print(f"t = {f['time']:.1f} s, Q = {f['gv.Q_secondario'] / 1e6:.2f} MW, surriscaldamento {f['gv.surriscaldamento']:.2f} K")
print("  parameter SI.SpecificEnthalpy h_tubi_regime[20] = {" + ", ".join(f"{x:.0f}" for x in h) + "}")
print("  parameter SI.Temperature T_parete_regime[20] = {" + ", ".join(f"{x:.2f}" for x in T) + "}")
