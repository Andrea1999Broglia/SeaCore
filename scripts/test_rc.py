#!/usr/bin/env python3
"""Valida SeaCore.Examples.RCCircuit contro la soluzione analitica
v_C(t) = V0 * (1 - exp(-t / (R*C))).

Uso: python3 scripts/test_rc.py
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
import pandas as pd

MODEL = "SeaCore.Examples.RCCircuit"
ROOT = Path(__file__).resolve().parent.parent
CSV = ROOT / "build" / f"{MODEL}_res.csv"
REL_TOL = 1e-3  # errore massimo ammesso, relativo a V0
# Devono coincidere con i parametri di CircuitoRC.mo (i parametri non finiscono nel CSV).
V0, R, C = 10.0, 1000.0, 1e-3


def main() -> int:
    r = subprocess.run([str(ROOT / "scripts" / "run.sh"), MODEL], capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stdout[-3000:], r.stderr[-3000:], sep="\n")
        print("FAIL: run.sh non è riuscito")
        return 1

    df = pd.read_csv(CSV)
    # Controllo di coerenza con le variabili disponibili nel CSV
    if not (np.isclose(df["resistor.R_actual"].iloc[0], R) and np.isclose(df["source.v"].iloc[-1], V0)):
        print("FAIL: parametri del test non coerenti con il modello (R o V0)")
        return 1
    t = df["time"].to_numpy()
    v_sim = df["capacitor.v"].to_numpy()
    v_ref = V0 * (1.0 - np.exp(-t / (R * C)))

    err = np.abs(v_sim - v_ref)
    i = int(err.argmax())
    tol = REL_TOL * V0
    print(f"V0={V0:g} V, R={R:g} Ohm, C={C:g} F, tau={R*C:g} s, campioni={len(t)}")
    print(f"errore massimo |v_sim - v_ref| = {err[i]:.3e} V a t={t[i]:g} s (tolleranza {tol:.1e} V)")
    if err[i] > tol:
        print("FAIL")
        return 1
    print("PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
