#!/usr/bin/env python3
"""Valida la batteria con il livellamento del carico (Electrical.Examples.TestBattery).

Due TG come in TestGrid (statismo 4 %, ritardo di turbina 1 s), carico di 30 MW; batteria da 30 MW e 10 MWh
(Electrical.Components.Battery) comandata da Controls.BatteryManagement: ai TG va il carico misurato con una rampa
massima di 5 MW/min, alla batteria la differenza.
- Regime iniziale: batteria a zero, stato di carica 0.5.
- Gradino di +20 MW a 10 s (entro la taglia): la batteria lo copre (P_TG + P_batteria = carico misurato); nel tratto
  in rampa dP_TG/dt = dP_max esatto.
- Gradino di -40 MW a 900 s (oltre la taglia): la batteria si ferma a -P_max finché la richiesta la supera e i TG
  prendono il resto (anti-windup, in ritardo di dP_max T_antiwindup).
- Conservazione dell'energia: E_nom (SOC finale - SOC iniziale) = -integrale della potenza delle celle; perdite delle
  celle = (1/eta - 1) dell'energia scaricata ed (1 - eta) di quella caricata.
- Bilancio del quadro a regime: turbine + batteria = carichi + perdite R i^2 dei generatori.

Uso: python3 scripts/test_battery.py [CSV]  (con un CSV, controlla quello invece di simulare)
"""
import sys

import numpy as np
import pandas as pd

from sim import Verifiche, run_model

MOD = "SeaCore.Electrical.Examples.TestBattery"
P_TG, eta, E_nom, P_max, dP_max = 55e6, 0.95, 10 * 3.6e9, 30e6, 5e6 / 60
R = (1 - 0.975) * 6600**2 / P_TG


def main() -> int:
    v = Verifiche()
    if len(sys.argv) > 1:
        df = pd.read_csv(sys.argv[1])
    else:
        df = run_model(MOD)
    t = df["time"].to_numpy()
    Pb = df["batteria.P_rete"].to_numpy()
    PTG = df["gestione.P_TG"].to_numpy()
    Pm = df["gestione.P_misurato"].to_numpy()
    soc = df["batteria.SOC"].to_numpy()

    def a(tt):
        return df.iloc[np.searchsorted(t, tt)]

    r = a(9.9)
    print(f"Regime: batteria {r['batteria.P_rete'] / 1e6:.3f} MW, SOC {r['batteria.SOC']:.4f}, {r['gen[1].f']:.3f} Hz")
    v.check("regime: batteria ferma [MW]", r["batteria.P_rete"] / 1e6, 1e-6)
    v.check("regime: SOC iniziale", r["batteria.SOC"] - 0.5, 1e-9)

    print("Gradino di +20 MW a 10 s")
    i = (t > 10.5) & (t < 890)
    v.check("batteria + TG = carico misurato [MW]", np.max(np.abs(PTG[i] + Pb[i] - Pm[i])) / 1e6, 1e-6)
    j = (t > 20) & (t < 150)
    pend = np.polyfit(t[j], PTG[j], 1)[0]
    print(f"      rampa dei TG {pend * 60 / 1e6:.4f} MW/min; batteria massima {Pb[i].max() / 1e6:.2f} MW")
    v.check("rampa dei TG = dP_max [rel]", pend / dP_max - 1, 1e-4)
    v.check("la batteria copre il gradino entro 2 s [MW]", 20 - Pb[np.searchsorted(t, 12)] / 1e6, 1.0)

    print("Gradino di -40 MW a 900 s (oltre la taglia)")
    k = (t > 902) & (df["gestione.P_rif"].to_numpy() < -P_max)
    print(f"      batteria alla taglia da 902 a {t[k][-1]:.1f} s; minima {Pb[k].min() / 1e6:.3f} MW")
    v.check("batteria alla taglia in carica [MW]", np.max(np.abs(Pb[k] + P_max)) / 1e6, 1e-6)
    # the anti-windup (1 s) brings the TG share to what the battery cannot take: P_TG = load + P_max at the exit
    r = a(t[k][-1] + 0.5)
    print(f"      TG dopo la saturazione {r['gestione.P_TG'] / 1e6:.3f} MW (carico + taglia "
          f"{(r['gestione.P_misurato'] + P_max) / 1e6:.3f} MW)")
    v.check("i TG prendono il resto (anti-windup) [MW]", (r["gestione.P_TG"] - r["gestione.P_misurato"] - P_max) / 1e6, 0.2)

    print("Energia")
    Pc = np.where(Pb > 0, Pb / eta, Pb * eta)
    integ = np.trapz(Pc, t)
    dE = E_nom * (soc[-1] - soc[0])
    print(f"      variazione dell'energia {dE / 3.6e9:.4f} MWh; integrale delle celle {-integ / 3.6e9:.4f} MWh")
    v.check("E_nom dSOC = -integrale P_celle [rel]", dE / -integ - 1, 1e-3)
    sc = np.trapz(np.clip(Pb, 0, None), t)
    ca = np.trapz(np.clip(Pb, None, 0), t)
    perdite = sc / eta - sc + (-ca) * (1 - eta)
    v.check("perdite = celle - quadro [rel]", (integ - np.trapz(Pb, t)) / perdite - 1, 1e-3)

    r = a(1799)
    carichi = r["servizi.P_assorbita"] + r["aggiunto.P_assorbita"]
    perd = 2 * R * r["gen[1].p.i"] ** 2
    print(f"Quadro a 1799 s: turbine {2 * r['ritardo[1].y'] / 1e6:.3f} MW, batteria {r['batteria.P_rete'] / 1e6:.3f} MW, "
          f"carichi {carichi / 1e6:.3f} MW")
    v.check("turbine + batteria = carichi + perdite [rel]",
            (2 * r["ritardo[1].y"] + r["batteria.P_rete"]) / (carichi + perd) - 1, 1e-4)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
