#!/usr/bin/env python3
"""Valida la rete elettrica quasi-stazionaria (Electrical.Examples.TestGrid).

Due TG in parallelo (J = 1500 kg m2 ciascuno, statismo 4 %, ritardo di turbina 1 s), carico di 30 MW e gradino di
+10 MW a 10 s.
- Regime: frequenza = 60 (1 - statismo P_turbina/P_TG); ripartizione uguale; bilancio
  potenza delle turbine = carichi + perdite R i^2 dei generatori.
- Subito dopo il gradino (la potenza delle turbine non è ancora cambiata): derivata della velocità
  dw/dt = -ΔP/(Σ J w) (equazione di oscillazione), con ΔP = variazione della potenza elettrica dei generatori
  (carico più perdite R i^2).
- Nuovo regime: calo di frequenza = 60 statismo ΔP_turbina/P_TG.

Uso: python3 scripts/test_grid.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCore.Electrical.Examples.TestGrid"
P_TG, stat, J, f_nom = 55e6, 0.04, 1500.0, 60.0
R = (1 - 0.975) * 6600**2 / P_TG


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    for tt in (9.99, 59.99):
        f = df.iloc[np.searchsorted(t, tt)]
        Pt = f["ritardo[1].y"]
        print(f"Regime a {tt} s: turbina {Pt / 1e6:.3f} MW per TG, frequenza {f['gen[1].f']:.4f} Hz")
        v.check("frequenza = 60 (1 - statismo P/P_TG) [Hz]", f["gen[1].f"] - f_nom * (1 - stat * Pt / P_TG), 1e-6)
        v.check("ripartizione uguale [rel]", f["gen[1].P_elettrica"] / f["gen[2].P_elettrica"] - 1, 1e-9)
        carichi = f["servizi.P_assorbita"] + f["aggiunto.P_assorbita"]
        perdite = 2 * R * f["gen[1].p.i"] ** 2
        v.check("turbine = carichi + perdite [rel]", 2 * Pt / (carichi + perdite) - 1, 1e-6)

    print("Gradino di +10 MW a 10 s")
    i = int(np.argmax(df["aggiunto.P_assorbita"].to_numpy() > 1e6))  # primo campione con il carico aggiunto
    j = i - 1
    w = 2 * np.pi * df["gen[1].f"][i]
    # variazione della potenza elettrica totale dei generatori, perdite R i^2 comprese
    Pel = lambda k: 2 * (df["gen[1].P_elettrica"][k] + R * df["gen[1].p.i"][k] ** 2)
    rif = -(Pel(i) - Pel(j)) / (2 * J * w)
    print(f"      dw/dt simulata {df['rotore[1].a'][i]:.3f} rad/s2, equazione di oscillazione {rif:.3f} rad/s2")
    v.check("derivata iniziale della velocità [rel]", df["rotore[1].a"][i] / rif - 1, 0.03)
    a, b = df.iloc[np.searchsorted(t, 9.99)], df.iloc[-1]
    df_rif = -f_nom * stat * (b["ritardo[1].y"] - a["ritardo[1].y"]) / P_TG
    print(f"      calo di frequenza {b['gen[1].f'] - a['gen[1].f']:.4f} Hz (statismo: {df_rif:.4f}); "
          f"minimo {df['gen[1].f'].min():.3f} Hz")
    v.check("calo di frequenza a regime = statismo [Hz]", (b["gen[1].f"] - a["gen[1].f"]) - df_rif, 1e-6)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
