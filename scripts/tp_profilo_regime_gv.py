#!/usr/bin/env python3
"""Profilo di regime del modulo GV SeaCoreTP con le correlazioni di ThermoPower (F6, A-TP-SG-06).

Come scripts/profilo_regime_gv.py per SeaCore: legge SeaCoreTP.SteamGenerator.Examples.TestHelicalSteamGenerator
(20 volumi, partenza a regime) a 299 s, prima del gradino di alimento, e stampa gli array h_tubi_regime (entalpie
d'uscita dei volumi, htilde) e T_parete_regime (Tvol della parete) da copiare in
src/SeaCoreTP/SteamGenerator/Data/HelicalSteamGeneratorTP.mo. La nave SeaCoreTP parte da questo profilo con i moduli in
fixedState. Va rilanciato se cambia il modulo GV o il suo punto di progetto.

Uso: python3 scripts/tp_profilo_regime_gv.py   (SIM_RIUSA=1 riusa build/)
"""
import numpy as np

import sim

N = 20
df = sim.run_model("SeaCoreTP.SteamGenerator.Examples.TestHelicalSteamGenerator")
f = df.iloc[np.searchsorted(df["time"].to_numpy(), 299.0)]
h = [f[f"gv.tubi.tubo.htilde[{k}]"] for k in range(1, N + 1)]
T = [f[f"gv.parete.Tvol[{k}]"] for k in range(1, N + 1)]
print(f"t = {f['time']:.1f} s, Q = {f['gv.Q_secondario'] / 1e6:.2f} MW, surriscaldamento {f['gv.surriscaldamento']:.2f} K")
print("    h_tubi_regime={" + ", ".join(f"{x:.0f}" for x in h) + "},")
print("    T_parete_regime={" + ", ".join(f"{x:.2f}" for x in T) + "});")
