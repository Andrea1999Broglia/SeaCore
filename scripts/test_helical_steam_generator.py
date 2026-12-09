#!/usr/bin/env python3
"""Valida il modulo GV once-through a tubi elicoidali (SteamGenerator.Examples.TestHelicalSteamGenerator).

Primario sul mantello in controcorrente (560 kg/s, ingresso a 310 °C), alimento a 141.7 °C, vapore a 5.5 MPa.
- Avviamento dai tubi pieni di liquido: regime in meno di 200 s (piccolo inventario d'acqua).
- Regime nominale: potenza del primario = potenza del secondario, portata di vapore = alimento; punto di progetto
  (90 MW, circa 25 K di surriscaldamento, primario in uscita a circa 280 °C).
- Gradino di alimento -10 % a 1200 s: nuovo regime con bilanci chiusi, surriscaldamento più alto, potenza più bassa,
  inventario più piccolo; conservazione della massa nel transitorio.
- Convergenza di griglia (G-12): lo stesso banco a 10, 20, 40, 80 e 160 nodi (TestHelicalSteamGeneratorN*) e il modulo
  quasi-statico a 20 (la nave), 40 e 80 nodi di parete, ciascuno con 4 sottonodi (TestHelicalSteamGeneratorQS[N*]):
  il surriscaldamento cresce coi nodi, al primo ordine circa; le due serie convergono allo stesso limite (Richardson
  sulle ultime tre griglie); il quasi-statico della nave coincide col modello a 80 nodi (stessa risoluzione) e sta
  entro 2 K e 0.3 % dal limite.
- PrimarioIntegraleConGV (primario integrale con i due moduli, barre ferme, alimento nominale, GV dal profilo di
  regime di G-07): P_reattore + P_pompe = Q_GV = potenza del vapore; nocciolo 280 -> 310 °C entro 1 K senza tarature;
  surriscaldamento circa 25 K; moduli simmetrici; pressurizzatore alla pressione nominale; nessuno scram.

Uso: python3 scripts/test_helical_steam_generator.py
"""
import sys

import numpy as np
from scipy.integrate import cumulative_trapezoid

from sim import Verifiche, run_model

MOD = "SeaCore.SteamGenerator.Examples.TestHelicalSteamGenerator"
N, M_VAPORE, T_GRADINO = 20, 39.6, 1200.0
# convergenza di griglia (G-12): nome corto del banco -> (modello, nodi); per il quasi-statico i nodi sono quelli di
# parete (e del primario), ciascuno con 4 sottonodi del secondario; la nave usa 20 nodi
GRIGLIA = {"TestHelicalSteamGeneratorN10": ("finite volume", 10), "TestHelicalSteamGenerator": ("finite volume", 20),
           "TestHelicalSteamGeneratorN40": ("finite volume", 40), "TestHelicalSteamGeneratorN80": ("finite volume", 80),
           "TestHelicalSteamGeneratorN160": ("finite volume", 160),
           "TestHelicalSteamGeneratorQS": ("quasi-static", 20), "TestHelicalSteamGeneratorQSN40": ("quasi-static", 40),
           "TestHelicalSteamGeneratorQSN80": ("quasi-static", 80)}
GRANDEZZE = ["Power [MW]", "Superheat [K]", "−10 % feed: Δ superheat [K]", "−10 % feed: Δ power [%]"]


def riga_convergenza(df, modello, nodi):
    """Regime prima del gradino (1199 s) e risposta al gradino di alimento -10 % (fine prova) di un banco del modulo."""
    t = df["time"].to_numpy()
    a = lambda c, tt: float(np.interp(tt, t, df[c].to_numpy()))  # noqa: E731
    t0, t1 = T_GRADINO - 1, t[-1] - 1
    sh0, q0 = a("gv.surriscaldamento", t0), a("Q_primario", t0)
    return {"Model": modello, "Nodes": nodi, "Power [MW]": q0 / 1e6, "Superheat [K]": sh0,
            "Inventory [kg]": a("gv.M_secondario", t0), "−10 % feed: Δ superheat [K]": a("gv.surriscaldamento", t1) - sh0,
            "−10 % feed: Δ power [%]": 100 * (a("Q_primario", t1) / q0 - 1)}


def richardson(valori):
    """Ordine osservato p e limite estrapolato dalle ultime tre griglie, ciascuna doppia della precedente."""
    d1, d2 = valori[-2] - valori[-3], valori[-1] - valori[-2]
    p = np.log2(d1 / d2)
    return p, valori[-1] + d2 / (2 ** p - 1)


def limiti(righe, modello):
    """Ordine e limite di Richardson di ogni grandezza per la serie `modello` (dict grandezza -> (p, limite))."""
    serie = sorted((r for r in righe if r["Model"] == modello), key=lambda r: r["Nodes"])
    return {g: richardson([r[g] for r in serie]) for g in GRANDEZZE}


def controlli_convergenza(v, righe):
    """Controlli di G-12 sulle righe di riga_convergenza (stessi nel test e nel notebook ipwr/03_steam_generator)."""
    fv = sorted((r for r in righe if r["Model"] == "finite volume"), key=lambda r: r["Nodes"])
    nave = next(r for r in righe if r["Model"] == "quasi-static" and r["Nodes"] == 20)
    f80 = next(r for r in fv if r["Nodes"] == 80)
    lim_fv, lim_qs = limiti(righe, "finite volume"), limiti(righe, "quasi-static")
    v("FV: superheat increases monotonically with the nodes", float(not np.all(np.diff([r["Superheat [K]"] for r in fv]) > 0)), 0)
    v("FV: observed order of convergence of the superheat between 1 and 2", float(not 1 < lim_fv["Superheat [K]"][0] < 2), 0)
    # il quasi-statico della nave coincide con FV80 (stessa risoluzione: 20 x 4 sottonodi), non con il limite
    v("ship quasi-static (20 nodes) vs 80-node FV: power [rel]", nave["Power [MW]"] / f80["Power [MW]"] - 1, 5e-3)
    v("ship quasi-static (20 nodes) vs 80-node FV: superheat [K]", nave["Superheat [K]"] - f80["Superheat [K]"], 0.5)
    # le due serie convergono allo stesso limite
    v("limits of the two series: superheat [K]", lim_qs["Superheat [K]"][1] - lim_fv["Superheat [K]"][1], 0.5)
    v("limits of the two series: power [rel]", lim_qs["Power [MW]"][1] / lim_fv["Power [MW]"][1] - 1, 5e-4)
    # errore di discretizzazione della nave rispetto al limite (dichiarato nei paper: entro 2 K e 0.3 %)
    v("ship quasi-static vs limit: superheat [K]", nave["Superheat [K]"] - lim_fv["Superheat [K]"][1], 2.0)
    v("ship quasi-static vs limit: power [rel]", nave["Power [MW]"] / lim_fv["Power [MW]"][1] - 1, 3e-3)


def valore(df, t, nome, tt):
    return df[nome].to_numpy()[min(np.searchsorted(t, tt), len(t) - 1)]


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()
    uscita = f"gv.tubi.m_flow[{N + 1}]"

    # regime: variazione relativa della potenza negli ultimi 100 s prima del gradino e a fine prova
    for nome, t1, m in [("nominale", T_GRADINO - 10, M_VAPORE), ("alimento -10 %", t[-1], 0.9 * M_VAPORE)]:
        print(f"Regime {nome} (t = {t1:.0f} s)")
        q1, q2 = valore(df, t, "Q_primario", t1), valore(df, t, "Q_secondario", t1)
        deriva = abs(q1 / valore(df, t, "Q_primario", t1 - 100) - 1)
        v.check("a regime: potenza stabile negli ultimi 100 s [rel]", deriva, 1e-5)
        v.check("energia: primario = secondario [rel]", q2 / q1 - 1, 1e-5)
        v.check("massa: vapore = alimento [rel]", valore(df, t, uscita, t1) / m - 1, 1e-6)
        sh = valore(df, t, "gv.surriscaldamento", t1)
        print(f"      {q1 / 1e6:.2f} MW, vapore {valore(df, t, 'gv.T_vapore', t1) - 273.15:.1f} °C ({sh:.1f} K di "
              f"surriscaldamento), primario in uscita {valore(df, t, 'T_primario_out', t1) - 273.15:.2f} °C, "
              f"Δp secondario {(valore(df, t, 'gv.tubi.medium[1].p', t1) - 5.5e6) / 1e3:.0f} kPa, "
              f"massa nei tubi {valore(df, t, 'gv.M_secondario', t1):.0f} kg")
    t0 = T_GRADINO - 10
    v.check("progetto: 90 MW [rel]", valore(df, t, "Q_primario", t0) / 90e6 - 1, 0.02)
    v.check("progetto: surriscaldamento 20-30 K", float(not 20 < valore(df, t, "gv.surriscaldamento", t0) < 30), 0)
    v.check("progetto: primario in uscita a 280 °C [K]", valore(df, t, "T_primario_out", t0) - 553.15, 1.0)

    # avviamento
    q = df["Q_primario"].to_numpy()
    q_reg = valore(df, t, "Q_primario", t0)
    t_reg = t[np.argmax((np.abs(q / q_reg - 1) < 1e-3) & (t > 1))]
    print(f"Avviamento dai tubi pieni: potenza entro lo 0.1 % del regime dopo {t_reg:.0f} s")
    v.check("avviamento: regime entro 200 s", float(t_reg > 200), 0)

    # gradino di alimento
    print("Gradino di alimento -10 %")
    tf = t[-1]
    d_sh = valore(df, t, "gv.surriscaldamento", tf) - valore(df, t, "gv.surriscaldamento", t0)
    d_q = valore(df, t, "Q_primario", tf) / valore(df, t, "Q_primario", t0) - 1
    d_m = valore(df, t, "gv.M_secondario", tf) - valore(df, t, "gv.M_secondario", t0)
    print(f"      surriscaldamento {d_sh:+.1f} K, potenza {100 * d_q:+.1f} %, massa nei tubi {d_m:+.0f} kg")
    v.check("segni: surriscaldamento su, potenza giù, inventario giù", float(not (d_sh > 0 and d_q < 0 and d_m < 0)), 0)
    sel = t >= t0
    m_in = df["alimento.m_flow_in"].to_numpy()[sel] if "alimento.m_flow_in" in df else df["portata.y"].to_numpy()[sel]
    integ = cumulative_trapezoid(m_in - df[uscita].to_numpy()[sel], t[sel], initial=0)
    dM = df["gv.M_secondario"].to_numpy()[sel] - df["gv.M_secondario"].to_numpy()[sel][0]
    v.check("massa: ΔM = integrale di (alimento - vapore) [rel]", np.max(np.abs(dM - integ)) / np.max(np.abs(dM)), 5e-3)

    print("Convergenza di griglia (G-12)")
    righe = [riga_convergenza(df if nome == MOD.split(".")[-1] else run_model(f"{MOD.rsplit('.', 1)[0]}.{nome}"), *mn)
             for nome, mn in GRIGLIA.items()]
    for r in righe:
        print(f"      {r['Model']:>13} {r['Nodes']:>4}: {r['Power [MW]']:.3f} MW, {r['Superheat [K]']:.2f} K, "
              f"{r['Inventory [kg]']:.0f} kg; gradino: {r['−10 % feed: Δ superheat [K]']:+.2f} K, "
              f"{r['−10 % feed: Δ power [%]']:+.2f} %")
    for m in ("finite volume", "quasi-static"):
        print(f"      limite di Richardson, {m}: " + "; ".join(f"{g} {lim:.3f} (p = {p:.2f})" for g, (p, lim) in limiti(righe, m).items()))
    controlli_convergenza(v.check, righe)

    print("PrimarioIntegraleConGV (primario integrale con i due moduli)")
    df = run_model("SeaCore.SteamGenerator.Examples.IntegralPrimaryWithSG")
    f = df.iloc[-1]
    P = f["primario.P_termica"] + f["primario.W_pompe"]
    Qgv = f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]
    Qv = f["Q_vapore[1]"] + f["Q_vapore[2]"]
    v.check("P_reattore + P_pompe = Q_GV [rel]", P / Qgv - 1, 1e-4)
    v.check("Q_GV = potenza del vapore [rel]", Qgv / Qv - 1, 1e-4)
    v.check("moduli simmetrici [rel]", f["primario.Q_gv[1]"] / f["primario.Q_gv[2]"] - 1, 1e-6)
    v.check("T ingresso nocciolo = 280 °C [K]", f["primario.nocciolo.T_ingresso"] - 553.15, 1.0)
    v.check("T uscita nocciolo = 310 °C [K]", f["primario.nocciolo.T_uscita"] - 583.15, 1.0)
    v.check("surriscaldamento circa 25 K [K]", f["gv[1].surriscaldamento"] - 25, 3)
    v.check("pressione del pressurizzatore = 15.5 MPa [MPa]", (f["primario.p_prz"] - 15.5e6) / 1e6, 0.05)
    v.check("nessuno scram", f["primario.nocciolo.protezioni.causa"], 0)
    print(f"      {f['primario.P_termica'] / 1e6:.2f} MW, {f['primario.nocciolo.T_ingresso'] - 273.15:.2f} -> "
          f"{f['primario.nocciolo.T_uscita'] - 273.15:.2f} °C, vapore {f['gv[1].T_vapore'] - 273.15:.1f} °C "
          f"({f['gv[1].surriscaldamento']:.1f} K), inventario {f['gv[1].M_secondario']:.0f} kg per modulo, "
          f"pressurizzatore {f['primario.p_prz'] / 1e6:.3f} MPa")
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
