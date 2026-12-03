#!/usr/bin/env python3
"""Valida attrito di Darcy e scambio Bifase del Tubo (TestTuboOnceThrough: tubo elicoidale once-through tipo iPWR, 5.8 MPa).

- Bilanci a regime: m (h_out - h_in) = Q, portata uscente = entrante, p_a - p_b = attrito - gravità.
- Attrito ricalcolato qui in modo indipendente, segmento per segmento, con le proprietà dei nodi esportate dal modello:
  fattore di Darcy (forma esplicita di Prandtl-Kármán della MSL, REF-10; raccordo laminare come nella MSL), moltiplicatore di Friedel (versione di 3R International 1979 della MSL, REF-06),
  fattore di Ito per l'elica. Controllo in liquido (potenza nulla) e da liquido a vapore surriscaldato.
- Ito: rapporto tra tubo elicoidale e diritto in liquido = [Re (D/D_spira)^2]^0.05.
- Continuità del gradiente d'attrito ai passaggi di fase (titolo 0 e 1), con le proprietà di saturazione del modello;
  vicino a 0 e a 1 (fascia 0.02) Friedel e Groeneveld sono raccordati linearmente al limite monofase.
- Confronto di letteratura: Friedel contro il modello omogeneo (viscosità di McAdams), stesso ordine di grandezza.
- Scambio termico ricalcolato qui in modo indipendente in ogni nodo (Dittus-Boelter con Jeschke, Chen con Forster-Zuber,
  Groeneveld, raccordi regStep) con la temperatura di parete e le proprietà esportate dal modello.
- Confronti di letteratura in ebollizione satura: surriscaldamento di parete contro Thom, coefficiente contro
  Gungor-Winterton (funzione della MSL, allo stesso flusso termico).
- Dryout: salto della temperatura di parete al titolo di dryout; continuità del flusso a titolo 0.

Uso: python3 scripts/test_pipe_once_through.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCore.ThermalHydraulics.Examples.TestPipeOnceThrough"
N, M_FLOW, L, D, D_SPIRA = 40, 0.1, 32.0, 0.0132, 1.0
A = np.pi * D**2 / 4
M_SMALL = 0.01 * M_FLOW


def smoother(func, nofunc, x):
    """Modelica.Fluid.Dissipation.Utilities.Functions.General.Stepsmoother."""
    if (x >= func and func > nofunc) or (x <= func and nofunc > func):
        return 1.0
    if (x <= nofunc and func > nofunc) or (x >= nofunc and nofunc > func):
        return 0.0
    m = np.pi / (func - nofunc)
    b = -np.pi / 2 - m * nofunc
    return (1 + np.tanh(np.tan(m * x + b))) / 2


def darcy(re):
    """Fattore di Darcy: 64/Re e Prandtl-Kármán esplicito (MSL, REF-10), raccordati tra 1025 e 1075."""
    re = max(1.0, re)
    f_turb = 1 / max(1e-300, 0.86859 * np.log(max(1.0, re / (1.964 * np.log(re) - 3.8215)))) ** 2
    return 64 / re * smoother(1025, 1075, re) + f_turb * smoother(1075, 1025, re)


def ito(re):
    """Rapporto f_elica/f_diritto (Ito 1959), raccordato a 1 come nel modello."""
    a = (max(1.0, re) * (D / D_SPIRA) ** 2) ** 0.05
    return 0.5 * (a + 1 + np.sqrt((a - 1) ** 2 + 1e-4))


def friedel(m_abs, x, d_l, d_v, mu_l, mu_v, sigma):
    """Moltiplicatore di Friedel, versione VDI per flusso orizzontale e verticale ascendente (come nella MSL)."""
    g = m_abs / A
    fr = g**2 / (9.81 * d_l**2 * D)
    we = g**2 * D / (sigma * d_l)
    f_g, f_l = darcy(g * D / mu_v), darcy(g * D / mu_l)
    e = (1 - x) ** 2 + x**2 * d_l / d_v * f_g / f_l
    return e + 3.43 * x**0.685 * (1 - x) ** 0.24 * (d_l / d_v) ** 0.8 * (mu_v / mu_l) ** 0.22 * (1 - mu_v / mu_l) ** 0.89 \
        / fr**0.048 / we**0.0334


def reg_step(x, y1, y2, x_small):
    """Modelica.Fluid.Utilities.regStep."""
    if x > x_small:
        return y1
    if x < -x_small:
        return y2
    return (x / x_small) * ((x / x_small) ** 2 - 3) * (y2 - y1) / 4 + (y1 + y2) / 2


X_DRYOUT, DX_DRYOUT = 0.85, 0.02


def flusso(n):
    """Flusso termico parete-fluido (W/m2) di Correlations.wallHeatFlux, dal dizionario n di un nodo."""
    k_el = 1 + 3.5 * D / D_SPIRA
    dt_sat = n["T_w"] - n["T_sat"]
    dt_p, dp_p = max(dt_sat, 0.0), max(n["p_sat_w"] - n["p"], 0.0)
    x = n["x"]
    xc, xg = min(max(x, 0.0), 0.999), min(max(x, 0.0), 1.0)
    re_l = max(1.0, n["G"] * (1 - xc) * D / n["mu_l"])
    h_l = k_el * 0.023 * re_l**0.8 * (n["cp_l"] * n["mu_l"] / n["k_l"]) ** 0.4 * n["k_l"] / D
    xtt_inv = (xc / (1 - xc)) ** 0.9 * (n["d_l"] / n["d_v"]) ** 0.5 * (n["mu_v"] / n["mu_l"]) ** 0.1
    f = max(1.0, 2.35 * (xtt_inv + 0.213) ** 0.736)
    s = 1 / (1 + 2.53e-6 * (re_l * f**1.25) ** 1.17)
    h_nb = 0.00122 * n["k_l"] ** 0.79 * n["cp_l"] ** 0.45 * n["d_l"] ** 0.49 / (
        n["sigma"] ** 0.5 * n["mu_l"] ** 0.29 * n["h_lv"] ** 0.24 * n["d_v"] ** 0.24) * dt_p**0.24 * dp_p**0.75
    q_chen = n["alpha"] * (n["T_w"] - n["T_b"]) + s * h_nb * dt_p if x <= 0 else f * h_l * dt_sat + s * h_nb * dt_p
    re_v, pr_v = n["G"] * D / n["mu_v"], n["cp_v"] * n["mu_v"] / n["k_v"]
    xg1 = min(xg, 1 - DX_ESTREMI)
    y = 1 - 0.1 * ((n["d_l"] / n["d_v"] - 1) * (1 - xg1)) ** 0.4
    h_pdo1 = 1.09e-3 * (re_v * (xg1 + n["d_v"] / n["d_l"] * (1 - xg1))) ** 0.989 * pr_v**1.41 * y ** (-1.15) * n["k_v"] / D
    h_pdo_v = 1.09e-3 * re_v**0.989 * pr_v**1.41 * n["k_v"] / D
    h_pdo = h_pdo1 if xg <= 1 - DX_ESTREMI else h_pdo1 + (h_pdo_v - h_pdo1) * (xg - (1 - DX_ESTREMI)) / DX_ESTREMI
    q_bif = reg_step(x - X_DRYOUT, h_pdo * dt_sat, q_chen, DX_DRYOUT)
    return reg_step(x - 1.05, n["alpha"] * (n["T_w"] - n["T_b"]), q_bif, 0.05)


def nodo_scambio(df, i, k):
    """Grandezze del nodo k all'indice di tempo i per il ricalcolo del flusso."""
    c = lambda v: df[f"tubo.{v}"][i]  # noqa: E731
    m = (c(f"m_flow[{k}]") if f"tubo.m_flow[{k}]" in df else M_FLOW, c(f"m_flow[{k + 1}]"))
    return {"T_w": c(f"heatPorts[{k}].T"), "T_b": c(f"medium[{k}].T"), "T_sat": c(f"sat[{k}].Tsat"),
            "p": c(f"medium[{k}].p"), "p_sat_w": c(f"p_sat_parete[{k}]"), "x": c(f"x[{k}]"),
            "G": np.sqrt(((m[0] + m[1]) / 2) ** 2 + M_SMALL**2) / A, "alpha": c(f"alpha[{k}]"),
            "h_lv": df[f"h_lv[{k}]"][i]} | {v: c(f"{v}[{k}]") for v in (
                "d_l", "d_v", "mu_l", "mu_v", "k_l", "k_v", "cp_l", "cp_v", "sigma")}


DX_ESTREMI = 0.02  # fascia di titolo vicino a 0 e a 1 con raccordo lineare (Correlations.frictionGradient)


def gradiente_bifase(m_abs, x, nodo, elica=True):
    """Gradiente bifase grezzo: f del tutto liquido, Friedel, Ito con viscosità omogenea (gradienteBifase)."""
    mu_hom = 1 / (x / nodo["mu_v"] + (1 - x) / nodo["mu_l"])
    k_el = ito(m_abs / A * D / mu_hom) if elica else 1.0
    phi2 = friedel(m_abs, x, nodo["d_l"], nodo["d_v"], nodo["mu_l"], nodo["mu_v"], nodo["sigma"])
    return darcy(m_abs / A * D / nodo["mu_l"]) * k_el * phi2 / (2 * D * A**2 * nodo["d_l"])


def monofase(m_abs, d, mu, elica=True):
    """Gradiente monofase: f(Re) e Ito con la viscosità del fluido."""
    return darcy(m_abs / A * D / mu) * (ito(m_abs / A * D / mu) if elica else 1.0) / (2 * D * A**2 * d)


def gradiente(m, nodo, elica=True, omogeneo=False, bifase=None):
    """dp/L = K m|m| con le proprietà di un nodo, come Correlations.frictionGradient (raccordi lineari agli estremi).
    omogeneo=True: modello omogeneo invece di Friedel; bifase=True: formula bifase grezza (per i limiti a 0 e 1)."""
    m_abs = np.sqrt(m**2 + M_SMALL**2)
    x = nodo["x"]
    if bifase:
        return gradiente_bifase(m_abs, x, nodo, elica)
    if x <= 0 or x >= 1 or bifase is False:
        return monofase(m_abs, nodo["d"], nodo["mu"], elica)
    if omogeneo:
        d_hom = 1 / (x / nodo["d_v"] + (1 - x) / nodo["d_l"])
        return monofase(m_abs, d_hom, nodo["mu"], elica)
    if x < DX_ESTREMI:
        k_l = monofase(m_abs, nodo["d_l"], nodo["mu_l"], elica)
        return k_l + (gradiente_bifase(m_abs, DX_ESTREMI, nodo, elica) - k_l) * x / DX_ESTREMI
    if x > 1 - DX_ESTREMI:
        k_v = monofase(m_abs, nodo["d_v"], nodo["mu_v"], elica)
        return k_v + (gradiente_bifase(m_abs, 1 - DX_ESTREMI, nodo, elica) - k_v) * (1 - x) / DX_ESTREMI
    return gradiente_bifase(m_abs, x, nodo, elica)


def attrito(df, i, tubo="tubo", **kw):
    """Perdita per attrito del tubo ricalcolata segmento per segmento all'indice di tempo i."""
    nodi = [{k: df[f"{tubo}.{c}[{n}]"][i] for k, c in [("x", "x"), ("mu", "mu"), ("d_l", "d_l"), ("d_v", "d_v"),
                                                        ("mu_l", "mu_l"), ("mu_v", "mu_v"), ("sigma", "sigma")]}
            | {"d": df[f"{tubo}.medium[{n}].d"][i]} for n in range(1, N + 1)]
    l_seg = np.r_[L / (2 * N), np.full(N - 1, L / N), L / (2 * N)]
    dp = 0.0
    for j in range(N + 1):
        # m_flow[1] è un alias della portata della sorgente e omc non lo scrive nel CSV
        m = df[f"{tubo}.m_flow[{j + 1}]"][i] if f"{tubo}.m_flow[{j + 1}]" in df else M_FLOW
        if j == 0:
            k = gradiente(m, nodi[0], **kw)
        elif j == N:
            k = gradiente(m, nodi[N - 1], **kw)
        else:
            k = (gradiente(m, nodi[j - 1], **kw) + gradiente(m, nodi[j], **kw)) / 2
        dp += k * l_seg[j] * m * np.sqrt(m**2 + M_SMALL**2)  # Modelica.Fluid.Utilities.regSquare
    return dp


def main() -> int:
    v = Verifiche()
    df = run_model(MOD)
    t = df["time"].to_numpy()

    for nome, tt in [("liquido (Q = 0)", 15.0), ("vapore surriscaldato (Q = 190 kW)", t[-1])]:
        i = min(np.searchsorted(t, tt), len(t) - 1)
        print(f"Regime in {nome}, t = {t[i]:.0f} s")
        q = df["potenza.y"][i]
        h_in = df["ingresso[1].ports[1].h_outflow"][i]  # la sorgente usa la pressione della sua porta
        h_out = df[f"tubo.medium[{N}].h"][i]
        if q > 0:
            v.check("energia: m (h_out - h_in) = Q [rel]", M_FLOW * (h_out - h_in) / q - 1, 1e-6)
        v.check("massa: portata uscente = entrante [rel]", df[f"tubo.m_flow[{N + 1}]"][i] / M_FLOW - 1, 1e-6)
        dp_f, dp_g = df["dp_attrito"][i], sum(df[f"tubo.dp_gravita[{j}]"][i] for j in range(1, N + 2))
        v.check("quantità di moto: p_a - p_b = attrito - gravità [rel]", (-df["tubo.dp"][i] - (dp_f - dp_g)) / dp_f, 1e-9)
        v.check("attrito ricalcolato (Darcy, Friedel, Ito) [rel]", attrito(df, i) / dp_f - 1, 1e-6)
        v.check("attrito del tubo diritto ricalcolato [rel]",
                attrito(df, i, "diritto", elica=False) / df["dp_attrito_diritto"][i] - 1, 1e-6)
        x = [df[f"tubo.x[{n}]"][i] for n in range(1, N + 1)]
        print(f"      attrito {dp_f / 1e3:.2f} kPa (diritto {df['dp_attrito_diritto'][i] / 1e3:.2f}), gravità "
              f"{-dp_g / 1e3:.2f} kPa; titolo {x[0]:.3f} -> {x[-1]:.3f}; uscita {df['T_out'][i] - 273.15:.1f} °C")

    i = np.searchsorted(t, 15.0)
    re = M_FLOW / A * D / df["tubo.mu[1]"][i]
    print(f"Ito in liquido: Re = {re:.0f}, Re (D/D_spira)^2 = {re * (D / D_SPIRA)**2:.1f}")
    v.check("Ito: elicoidale/diritto nel primo nodo = [Re (D/D_spira)^2]^0.05 [rel]",
            df["tubo.K_attrito[1]"][i] / df["diritto.K_attrito[1]"][i] / (re * (D / D_SPIRA) ** 2) ** 0.05 - 1, 1e-3)

    # continuità ai passaggi di fase: il ricalcolo coincide col modello nodo per nodo, quindi si valuta il gradiente
    # ai due lati di titolo 0 e 1 con le proprietà di saturazione di un nodo in bifase (Friedel è ripido vicino a 0 e 1,
    # ma continuo)
    i = len(t) - 1
    n2 = next(n for n in range(1, N + 1) if 0 < df[f"tubo.x[{n}]"][i] < 1)
    sat = {k: df[f"tubo.{k}[{n2}]"][i] for k in ("d_l", "d_v", "mu_l", "mu_v", "sigma")}
    for x0, d, mu in [(0.0, sat["d_l"], sat["mu_l"]), (1.0, sat["d_v"], sat["mu_v"])]:
        k_mono = gradiente(M_FLOW, sat | {"x": x0, "d": d, "mu": mu}, bifase=False)
        k_bi = gradiente(M_FLOW, sat | {"x": x0, "d": d, "mu": mu}, bifase=True)
        v.check(f"continuità del gradiente d'attrito a titolo {x0:.0f}: limite bifase = monofase [rel]", k_bi / k_mono - 1, 1e-12)
    # Friedel è ripido vicino a titolo 1 ((1 - x)^0.24): il modello lo raccorda linearmente in 1 - 0.02 .. 1
    x1 = 0.999
    mu1 = 1 / (x1 / sat["mu_v"] + (1 - x1) / sat["mu_l"])
    grezzo = gradiente(M_FLOW, sat | {"x": x1, "d": sat["d_v"], "mu": mu1}, bifase=True)
    raccordo = gradiente(M_FLOW, sat | {"x": x1, "d": sat["d_v"], "mu": mu1})
    k_v = gradiente(M_FLOW, sat | {"x": 1.0, "d": sat["d_v"], "mu": sat["mu_v"]}, bifase=False)
    print(f"      a titolo 0.999: Friedel {100 * (grezzo / k_v - 1):+.1f} % sul limite del vapore, con il raccordo "
          f"{100 * (raccordo / k_v - 1):+.1f} %")

    omog = attrito(df, i, omogeneo=True)
    print(f"Friedel / omogeneo (McAdams): {df['dp_attrito'][i] / omog:.3f}")
    v.check("Friedel e omogeneo nello stesso ordine di grandezza (rapporto 0.7-2)",
            float(not 0.7 < df["dp_attrito"][i] / omog < 2), 0)

    print(f"Scambio termico a regime, t = {t[i]:.0f} s")
    nodi = [nodo_scambio(df, i, k) for k in range(1, N + 1)]
    q = np.array([df[f"q[{k}]"][i] for k in range(1, N + 1)])
    v.check("flusso ricalcolato (Dittus-Boelter, Chen, Groeneveld) [rel, max sui nodi]",
            np.max(np.abs(np.array([flusso(n) for n in nodi]) / q - 1)), 1e-6)
    x = np.array([n["x"] for n in nodi])
    dt_w = np.array([n["T_w"] - n["T_sat"] for n in nodi])
    sat = (x > 0.05) & (x < 0.6)
    thom = np.array([df[f"dT_thom[{k}]"][i] for k in range(1, N + 1)])
    h_chen = q / dt_w
    gw = np.array([df[f"alpha_GW[{k}]"][i] for k in range(1, N + 1)])
    print(f"      ebollizione satura (0.05 < x < 0.6): parete {dt_w[sat].min():.1f}..{dt_w[sat].max():.1f} K sopra la "
          f"saturazione (Thom {thom[sat].mean():.1f} K); Chen/Gungor-Winterton {np.min(h_chen[sat] / gw[sat]):.2f}.."
          f"{np.max(h_chen[sat] / gw[sat]):.2f}")
    v.check("Chen contro Thom: surriscaldamento di parete entro il 50 % [rel, max]",
            np.max(np.abs(dt_w[sat] / thom[sat] - 1)), 0.5)
    v.check("Chen contro Gungor-Winterton (MSL): coefficiente entro il 30 % [rel, max]",
            np.max(np.abs(h_chen[sat] / gw[sat] - 1)), 0.3)
    prima, dopo = x < X_DRYOUT - DX_DRYOUT, (x > X_DRYOUT + DX_DRYOUT) & (x < 1)
    salto = dt_w[dopo].min() - dt_w[prima & (x > 0)].max()
    print(f"      dryout a x = {X_DRYOUT}: parete da {dt_w[prima & (x > 0)].max():.1f} a {dt_w[dopo].min():.1f} K sopra la "
          f"saturazione; coefficiente post-dryout {np.mean(q[dopo] / dt_w[dopo]) / 1e3:.2f} kW/m2K")
    v.check("dryout: la parete sale di oltre 20 K", float(salto <= 20), 0)
    # continuità a titolo 0: stesso nodo in bifase, valutato ai due lati con T_b = T_sat e alpha monofase del liquido saturo
    n0 = dict(nodi[int(np.argmax(sat))])
    pr = n0["cp_l"] * n0["mu_l"] / n0["k_l"]
    re = n0["G"] * D / n0["mu_l"]
    n0 |= {"T_b": n0["T_sat"], "alpha": (1 + 3.5 * D / D_SPIRA) * ((0.023 * re**0.8 * pr**0.4) ** 4 + 3.66**4) ** 0.25
           * n0["k_l"] / D}
    q_meno, q_piu = flusso(n0 | {"x": -1e-12}), flusso(n0 | {"x": 1e-12})
    v.check("continuità del flusso a titolo 0 [rel]", q_piu / q_meno - 1, 1e-6)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
