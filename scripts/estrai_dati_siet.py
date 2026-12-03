#!/usr/bin/env python3
"""Estrae dalla tesi di M. Colombo (REF-41) i dati SIET di attrito usati nel benchmark (V-19).

Le figure 2.9-2.12 della tesi sono disegni vettoriali: la pagina si converte in SVG (pdftocairo) e si leggono le
coordinate esatte dei marcatori colorati, convertite in valori con la scala degli assi (linee nere degli assi; fondo
scala dalle etichette della figura). Ogni condizione di prova bifase appare come una colonna verticale di marcatori:
si riportano media, minimo e massimo della colonna.

Uso: python3 scripts/estrai_dati_siet.py <PhD_Thesis_Marco_Colombo.pdf> [cartella_di_lavoro]
Scrive i dati (senza intestazione) in <cartella_di_lavoro>/siet_dp_condizioni.csv e siet_f_monofase.csv; le intestazioni
con la provenienza sono quelle dei file in scripts/dati_letteratura/ (da ricopiare se i dati si rigenerano).
PDF: https://www.politesi.polimi.it/handle/10589/74250
"""
import re
import subprocess
import sys
from pathlib import Path

import numpy as np
import pandas as pd

COLORI = {"rgb(0%, 19.993591%, 80.076599%)": 30, "rgb(100%, 0%, 0%)": 40, "rgb(0%, 100%, 0%)": 60}
# assi della pagina 27 (in punti dell'SVG): x0, x1 per titolo 0 e 1; y0, y1 per 0 e il fondo scala ym [kPa/m]
ASSI_BIFASE = [dict(G=200, x0=110.05, x1=284.4, y0=402.95, y1=280.6, ym=3.0),
               dict(G=600, x0=346.8, x1=517.3, y0=403.8, y1=279.7, ym=45.0),
               dict(G=400, x0=200.9, x1=435.7, y0=689.7, y1=520.2, ym=16.0)]
ASSI_MONOFASE = dict(x0=176.1, x1=450.5, xm=30000.0, y0=301.7, y1=95.6, ym=0.08)  # pagina 26


def marcatori(svg):
    """Centri (colore, cx, cy) dei tracciati riempiti di colore."""
    for a in re.findall(r"<path([^>]*)/>", Path(svg).read_text()):
        f, d = re.search(r'fill="([^"]*)"', a), re.search(r' d="([^"]*)"', a)
        if f and d:
            v = [float(t) for t in re.findall(r"-?\d+\.?\d*", d.group(1))]
            xs, ys = v[0::2], v[1::2]
            if xs:
                yield f.group(1), (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2


def svg_pagina(pdf, pagina, cartella):
    out = Path(cartella) / f"colombo_p{pagina}.svg"
    subprocess.run(["pdftocairo", "-svg", "-f", str(pagina), "-l", str(pagina), str(pdf), str(out)], check=True)
    return out


def bifase(pdf, cartella):
    pts = []
    for colore, cx, cy in marcatori(svg_pagina(pdf, 27, cartella)):
        if colore not in COLORI:
            continue
        for ax in ASSI_BIFASE:
            if ax["x0"] - 2 <= cx <= ax["x1"] + 2 and ax["y1"] - 2 <= cy <= ax["y0"] + 2:
                x = (cx - ax["x0"]) / (ax["x1"] - ax["x0"])
                y = (ax["y0"] - cy) / (ax["y0"] - ax["y1"]) * ax["ym"]
                if x > 0.08:  # i marcatori della legenda stanno a x < 0.08
                    pts.append((ax["G"], COLORI[colore], x, y))
    df = pd.DataFrame(sorted(set(pts)), columns=["G", "p", "x", "y"])
    righe = []
    for (G, p), g in df.groupby(["G", "p"]):
        g = g.sort_values("x")
        gruppo = np.cumsum(np.r_[0, np.diff(g.x.to_numpy()) > 0.02])  # una colonna di marcatori per condizione
        for k in np.unique(gruppo):
            h = g[gruppo == k]
            righe.append((G, p, round(h.x.mean(), 3), round(h.y.mean(), 3), round(h.y.min(), 3), round(h.y.max(), 3), len(h)))
    return pd.DataFrame(righe, columns=["G_kg_m2s", "p_bar", "x", "dpdz_media_kPa_m", "dpdz_min", "dpdz_max", "n_marcatori"])


def monofase(pdf, cartella):
    a = ASSI_MONOFASE
    pts = {(round((cx - a["x0"]) / (a["x1"] - a["x0"]) * a["xm"]), round((a["y0"] - cy) / (a["y0"] - a["y1"]) * a["ym"], 5))
           for colore, cx, cy in marcatori(svg_pagina(pdf, 26, cartella)) if colore == "rgb(100%, 0%, 0%)"}
    return pd.DataFrame(sorted(pts), columns=["Re", "fD"])


def main() -> int:
    pdf = Path(sys.argv[1])
    cartella = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("build/fonti")
    cartella.mkdir(parents=True, exist_ok=True)
    b, m = bifase(pdf, cartella), monofase(pdf, cartella)
    b.to_csv(cartella / "siet_dp_condizioni.csv", index=False)
    m.to_csv(cartella / "siet_f_monofase.csv", index=False)
    print(f"{len(b)} condizioni bifase, {len(m)} punti monofase -> {cartella}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
