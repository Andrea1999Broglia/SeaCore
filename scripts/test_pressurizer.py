#!/usr/bin/env python3
"""Valida Primary.Components.Pressurizer (modello TestPressurizzatore).

Sequenza: insurge 20 kg/s a 310 °C (10-40 s), outsurge 20 kg/s (70-100 s), riscaldatori +500 kW (130-170 s),
spray 5 kg/s a 280 °C (200-230 s). Due pressurizzatori con gli stessi ingressi: 'prz' (scambi tra le regioni,
perdite 50 kW compensate dai riscaldatori) e 'adiabatico' (nessuno scambio, nessuna perdita).

- Conservazione: M(t) - M(0) = massa entrata; U(t) - U(0) = energia entrata (porte + riscaldatori - perdite).
  Gli stati sono (p, h): vicino al punto critico (15-20 MPa) densità ed energia IF97 e le loro derivate non sono
  coerenti oltre ~1e-4, e l'errore non dipende dalla tolleranza del solutore (verificato fino a 1e-10). È limitato
  (non deriva): la tolleranza è 1e-3 della quantità scambiata.
- Adiabatico: la regione del vapore non scambia massa né calore, quindi durante insurge e outsurge la sua
  compressione è isentropica: s_v costante (verifica il lavoro p dV tra le regioni), a meno della stessa
  incoerenza IF97 (tolleranza 2e-4 relativa).
- Segni: insurge e riscaldatori alzano la pressione; outsurge e spray la abbassano.
- Il vapore che cede il surriscaldamento al liquido limita la salita di pressione rispetto al caso adiabatico.
- Regime iniziale (riscaldatori = perdite): pressione ferma.

Uso: python3 scripts/test_pressurizer.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCore.Primary.Examples.TestPressurizer"


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()

    def a(nome, tt):
        return df[nome].to_numpy()[np.searchsorted(t, tt)]

    print("Conservazione (prz, con scambi e perdite)")
    dM = df["prz.M_tot"] - df["prz.M_tot"][0]
    dU = df["prz.U_tot"] - df["prz.U_tot"][0]
    v.check("massa: ΔM = massa entrata [rel]", np.max(np.abs(dM - df["M_in"])) / np.max(np.abs(df["M_in"])), 1e-3)
    v.check("energia: ΔU = energia entrata [rel]", np.max(np.abs(dU - df["E_in"])) / np.max(np.abs(df["E_in"])), 1e-3)

    print("Adiabatico: compressione isentropica del vapore")
    sel = (t > 10) & (t < 100)
    s = df["adiabatico.s_v"].to_numpy()[sel]
    v.check("s_v costante durante insurge e outsurge [rel]", np.ptp(s) / s.mean(), 2e-4)

    print("Segni della risposta (prz)")
    dp_in = a("prz.p", 40) - a("prz.p", 10)
    dp_out = a("prz.p", 100) - a("prz.p", 70)
    dp_risc = a("prz.p", 170) - a("prz.p", 130)
    dp_spray = a("prz.p", 230) - a("prz.p", 200)
    print(f"      Δp: insurge {dp_in / 1e6:+.2f} MPa (adiabatico {(a('adiabatico.p', 40) - a('adiabatico.p', 10)) / 1e6:+.2f}), "
          f"outsurge {dp_out / 1e6:+.2f}, riscaldatori {dp_risc / 1e6:+.3f}, spray {dp_spray / 1e6:+.3f} MPa")
    v.check("insurge: la pressione sale", float(dp_in <= 0), 0)
    v.check("outsurge: la pressione scende", float(dp_out >= 0), 0)
    v.check("riscaldatori: la pressione sale", float(dp_risc <= 0), 0)
    v.check("spray: la pressione scende", float(dp_spray >= 0), 0)
    v.check("insurge: salita minore che nel caso adiabatico", float(dp_in >= a("adiabatico.p", 40) - a("adiabatico.p", 10)), 0)

    print("Regime iniziale (riscaldatori = perdite)")
    v.check("pressione ferma nei primi 10 s [Pa]", a("prz.p", 9.9) - df["prz.p"][0], 5e3)
    lv = df["prz.livello"].to_numpy()
    print(f"      livello: {lv[0]:.2f} m -> {lv.max():.2f} m (insurge) -> {lv[-1]:.2f} m (fine)")
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
