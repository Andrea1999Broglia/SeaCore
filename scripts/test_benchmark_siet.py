#!/usr/bin/env python3
"""Benchmark della libreria contro i dati sperimentali del tubo elicoidale SIET (findings V-19, V-20).

Dati in scripts/dati_letteratura/ (provenienza nelle intestazioni e nel README; fonti REF-41, REF-42 in docs/REFERENCES.md).
Modello: ThermalHydraulics.Examples.BenchmarkSIETFriction, che valuta le funzioni della libreria (Correlations.darcyFactor,
fattoreElica, gradienteAttrito) nella geometria SIET (d = 12,53 mm, elica da 1,0 m).

- Monofase turbolento (Re > 5000, fig. 2.9 di REF-41): fattore d'attrito della libreria (tubo liscio x rapporto di Ito)
  entro il 10 % in media; controllo della digitalizzazione: la forma esplicita di Ito dà lo scarto medio della tesi
  (3,75 %, Tabella 3.4) entro 1,5 punti.
- Bifase adiabatico (68 condizioni, fig. 2.10-2.12): statistiche per flusso di massa; vapore a x = 1 entro il 10 % (il
  fattore d'elica serve: senza, -20 %); alle condizioni più vicine al modulo GV (600 kg/m2s, 6 MPa, x >= 0.25) scarto
  medio sotto il 30 % e sottostima a titoli intermedi (L-11).
- Correlazione elicoidale di Colombo (REF-41, eq. 5.19, tarata sui dati SIET diabatici di Santini 2008; qui confrontata
  con i dati adiabatici, un insieme diverso): la funzione della libreria coincide con la reimplementazione in Python;
  nel campo del modulo GV (G >= 400 kg/m2s, x 0.3-0.8) scarto medio sotto il 20 %, quasi senza errore sistematico e
  minore di Friedel x Ito.
- Dryout (fig. 4 di REF-42): il titolo di dryout del modulo (0,85, A-TH-14) cade nel campo misurato del primo dryout a
  p >= 55 bar e G >= 400 kg/m2s.

Uso: python3 scripts/test_benchmark_siet.py   (SIM_RIUSA=1 riusa la simulazione riuscita in build/)
"""
import re
import sys
from pathlib import Path

import numpy as np
import pandas as pd

from sim import ROOT, Verifiche, run_model

MOD = "SeaCore.ThermalHydraulics.Examples.BenchmarkSIETFriction"
DATI = Path(__file__).resolve().parent / "dati_letteratura"
D, D_SPIRA = 0.01253, 1.0
COMBO = {(200, 30): 1, (200, 40): 2, (200, 60): 3, (400, 30): 4, (400, 40): 5, (400, 60): 6, (600, 30): 7, (600, 40): 8,
         (600, 60): 9}  # (G, p) -> indice dei vettori del modello
ITO_TESI = 3.75  # [%] scarto medio della forma esplicita di Ito sui dati turbolenti SIET (REF-41, Tabella 3.4)


def leggi(nome):
    return pd.read_csv(DATI / nome, comment="#")


def bifase(m):
    """Confronto del gradiente d'attrito bifase: una riga per condizione sperimentale."""
    d = leggi("siet_attrito_bifase.csv")
    t = m["time"].to_numpy()
    d["elica"] = [np.interp(r.x, t, m[f"dpdz[{COMBO[(r.G_kg_m2s, r.p_bar)]}]"]) / 1e3 for r in d.itertuples()]
    d["diritto"] = [np.interp(r.x, t, m[f"dpdz_diritto[{COMBO[(r.G_kg_m2s, r.p_bar)]}]"]) / 1e3 for r in d.itertuples()]
    d["colombo"] = [np.interp(r.x, t, m[f"dpdz_colombo[{COMBO[(r.G_kg_m2s, r.p_bar)]}]"]) / 1e3 for r in d.itertuples()]
    d["err_colombo"] = d.colombo / d.dpdz_media_kPa_m - 1
    d["err"] = d.elica / d.dpdz_media_kPa_m - 1
    d["err_diritto"] = d.diritto / d.dpdz_media_kPa_m - 1
    return d


def monofase(m):
    """Confronto del fattore d'attrito monofase turbolento (Re > 5000)."""
    d = leggi("siet_attrito_monofase.csv")
    d = d[d.Re > 5000].copy()
    d["libreria"] = np.interp(d.Re, m["Re_1f"], m["f_1f"])
    d["ito_esplicito"] = 0.304*d.Re**-0.25 + 0.029*(D/D_SPIRA)**0.5  # Ito (1959), forma della Tabella 3.2 di REF-41
    return d


def colombo(G, x, d_l, d_v, mu_l, mu_v, d=D, D_coil=D_SPIRA):
    """Gradiente d'attrito bifase [Pa/m] della correlazione di Colombo (REF-41, eq. 5.12, 5.9, 5.16, 5.15, 5.4, 5.19)."""
    Re_l = G*(1 - x)*d/mu_l
    f_l = 0.304*Re_l**-0.25 + 0.029*(d/D_coil)**0.5
    chi2 = ((1 - x)/x)**1.8*d_v/d_l*(mu_l/mu_v)**0.2
    phi2_lm = 1 + 10/np.sqrt(chi2) + 1/chi2
    d_m = 1/(x/d_v + (1 - x)/d_l)
    return 0.13*phi2_lm*(Re_l*np.sqrt(d/D_coil))**0.15*(d_m/d_l)**-0.37*f_l*(G*(1 - x))**2/(2*d_l*d)


def x_dryout_modulo():
    s = (ROOT / "src/SeaCore/SteamGenerator/Data/HelicalSteamGenerator.mo").read_text()
    return float(re.search(r"x_dryout\([^)]*\)\s*=\s*([0-9.]+)", s).group(1))


def main() -> int:
    v = Verifiche()
    m = run_model(MOD)

    print("Monofase turbolento (Re > 5000)")
    mf = monofase(m)
    e_lib = mf.libreria/mf.fD - 1
    e_ito = mf.ito_esplicito/mf.fD - 1
    print(f"      libreria: scarto medio {100*e_lib.abs().mean():.1f} %, medio con segno {100*e_lib.mean():+.1f} %, "
          f"massimo {100*e_lib.abs().max():.1f} %; Ito esplicito {100*e_ito.abs().mean():.1f} % (tesi {ITO_TESI} %)")
    v.check("digitalizzazione: Ito esplicito come nella tesi [punti %]", 100*e_ito.abs().mean() - ITO_TESI, 1.5)
    v.check("libreria: scarto medio del fattore d'attrito [rel]", e_lib.abs().mean(), 0.10)

    print("Bifase adiabatico")
    b = bifase(m)
    for G, g in b.groupby("G_kg_m2s"):
        print(f"      G = {G:.0f}: scarto medio {100*g.err.abs().mean():.1f} %, con segno {100*g.err.mean():+.1f} % "
              f"(tubo diritto {100*g.err_diritto.abs().mean():.1f} %, {100*g.err_diritto.mean():+.1f} %)")
    print(f"      tutti: scarto medio {100*b.err.abs().mean():.1f} %, con segno {100*b.err.mean():+.1f} %, "
          f"entro +-30 %: {100*(b.err.abs() < 0.3).mean():.0f} %")
    vap = b[b.x >= 0.999]
    v.check("vapore (x = 1): elica entro il 10 % [rel]", vap.err.abs().max(), 0.10)
    v.check("vapore (x = 1): senza fattore d'elica sottostima oltre il 15 %", float(vap.err_diritto.max() > -0.15), 0)
    mod = b[(b.G_kg_m2s == 600) & (b.p_bar == 60) & (b.x >= 0.25)]
    print(f"      600 kg/m2s, 6 MPa, x >= 0.25: " + ", ".join(f"x={r.x:.2f} {100*r.err:+.0f} %" for r in mod.itertuples()))
    v.check("modulo GV (600 kg/m2s, 6 MPa): scarto medio [rel]", mod.err.abs().mean(), 0.30)
    v.check("modulo GV: sottostima a titoli intermedi 0.45-0.7 (L-11)",
            float(not (mod[(mod.x > 0.45) & (mod.x < 0.7)].err < 0).all()), 0)

    print("Correlazione elicoidale di Colombo (REF-41)")
    t = m["time"].to_numpy()
    sel = (t > 0.05) & (t < 0.95)
    scarto = 0.0
    for (G, p), i in COMBO.items():
        ref = colombo(G, t[sel], *(m[f"{c}[{i}]"].to_numpy()[sel] for c in ("d_l", "d_v", "mu_l", "mu_v")))
        scarto = max(scarto, np.max(np.abs(m[f"dpdz_colombo[{i}]"].to_numpy()[sel]/ref - 1)))
    v.check("Colombo: libreria = reimplementazione in Python (0.05 < x < 0.95) [rel]", scarto, 1e-9)
    bf = b[b.x < 0.999]
    campo = bf[(bf.G_kg_m2s >= 400) & (bf.x > 0.3) & (bf.x < 0.8)]
    for nome, g in (("tutti i dati bifase", bf), ("G >= 400, x 0.3-0.8", campo)):
        print(f"      {nome} ({len(g)}): Colombo scarto medio {100*g.err_colombo.abs().mean():.1f} %, con segno "
              f"{100*g.err_colombo.mean():+.1f} %; Friedel x Ito {100*g.err.abs().mean():.1f} %, {100*g.err.mean():+.1f} %")
    v.check("Colombo, campo del modulo: scarto medio [rel]", campo.err_colombo.abs().mean(), 0.20)
    v.check("Colombo, campo del modulo: errore sistematico [rel]", campo.err_colombo.mean(), 0.05)
    v.check("Colombo, campo del modulo: meglio di Friedel x Ito",
            float(campo.err_colombo.abs().mean() >= campo.err.abs().mean()), 0)

    print("Dryout")
    dr = leggi("siet_dryout.csv")
    alta = dr[(dr.p_bar >= 55) & (dr.G_kg_m2s >= 400)]
    xd = x_dryout_modulo()
    print(f"      primo dryout misurato a p >= 55 bar, G >= 400: {alta.x_primo_dryout.min():.3f}..{alta.x_primo_dryout.max():.3f}; "
          f"modulo GV: {xd}")
    v.check("titolo di dryout del modulo nel campo misurato",
            float(not alta.x_primo_dryout.min() <= xd <= alta.x_primo_dryout.max()), 0)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
