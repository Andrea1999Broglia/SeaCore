#!/usr/bin/env python3
"""Analizza un CSV di risultati OpenModelica e salva un grafico PNG.

Uso: python3 scripts/analizza.py build/<risultati>.csv [--plot v1,v2] [--out build/plot.png] [--n 6]
"""
import argparse
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402
import pandas as pd  # noqa: E402


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("csv", type=Path)
    ap.add_argument("--plot", help="variabili da graficare, separate da virgola")
    ap.add_argument("--out", type=Path, help="PNG di output (default: <csv>.png)")
    ap.add_argument("--n", type=int, default=6, help="numero di variabili se --plot non è dato")
    args = ap.parse_args()

    if not args.csv.is_file():
        print(f"ERRORE: file non trovato: {args.csv}", file=sys.stderr)
        return 1

    df = pd.read_csv(args.csv)
    df.columns = [c.strip().strip('"') for c in df.columns]
    if "time" not in df.columns:
        print("ERRORE: colonna 'time' assente", file=sys.stderr)
        return 1

    t = df["time"]
    vars_ = [c for c in df.columns if c != "time"]
    num = df[vars_].apply(pd.to_numeric, errors="coerce")

    print(f"File: {args.csv}")
    print(f"Campioni: {len(df)}   Variabili: {len(vars_)}")
    print(f"Tempo: {t.iloc[0]:g} -> {t.iloc[-1]:g} (tempo finale raggiunto: {t.iloc[-1]:g})")

    bad = False
    nan_cols = [c for c in vars_ if num[c].isna().any()]
    inf_cols = [c for c in vars_ if np.isinf(num[c]).any()]
    if nan_cols:
        bad = True
        print(f"ATTENZIONE: NaN in {len(nan_cols)} variabili: {', '.join(nan_cols)}")
    if inf_cols:
        bad = True
        print(f"ATTENZIONE: Inf in {len(inf_cols)} variabili: {', '.join(inf_cols)}")

    const_cols = [c for c in vars_ if num[c].nunique(dropna=True) <= 1]
    varying = [c for c in vars_ if c not in const_cols]
    if const_cols:
        print(f"Variabili costanti ({len(const_cols)}): {', '.join(const_cols)}")

    print()
    w = max([len(c) for c in vars_] + [9])
    print(f"{'variabile':<{w}} {'min':>13} {'max':>13} {'finale':>13}")
    for c in vars_:
        s = num[c]
        print(f"{c:<{w}} {s.min():>13.6g} {s.max():>13.6g} {s.iloc[-1]:>13.6g}")

    if args.plot:
        sel = [v.strip() for v in args.plot.split(",") if v.strip()]
        missing = [v for v in sel if v not in df.columns]
        if missing:
            print(f"ERRORE: variabili inesistenti: {', '.join(missing)}", file=sys.stderr)
            return 1
    else:
        sel = varying[: args.n]
    if not sel:
        print("Nessuna variabile da graficare.")
        return 1 if bad else 0

    out = args.out or args.csv.with_suffix(".png")
    out.parent.mkdir(parents=True, exist_ok=True)
    fig, axes = plt.subplots(len(sel), 1, sharex=True, figsize=(9, 2.4 * len(sel)), squeeze=False)
    for ax, v in zip(axes[:, 0], sel):
        ax.plot(t, num[v])
        ax.set_ylabel(v)
        ax.grid(True, alpha=0.3)
    axes[-1, 0].set_xlabel("time [s]")
    fig.suptitle(args.csv.name)
    fig.tight_layout()
    fig.savefig(out, dpi=110)
    print(f"\nGrafico salvato: {out}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
