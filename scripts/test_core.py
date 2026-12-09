#!/usr/bin/env python3
"""Valida il Nocciolo assemblato (banco prova con portata e temperatura di ingresso imposte).

- Stazionario: n costante, reattività nulla, bilancio P = m (h_out - h_in); riscaldamento diretto del refrigerante
  = 2.6% della potenza, salto combustibile-refrigerante = 0.974 P/UA.
- 10 nodi assiali, coseno troncato: potenza cumulata nel refrigerante = integrale analitico del coseno ai bordi dei
  nodi; salto combustibile-refrigerante = (1 - f_mod) forma_i P n / UA; posizione e valore del massimo della T del
  combustibile contro il profilo continuo T_f(z) = T_in + dT_c F(z) + (1 - f_mod) P H f(z)/UA.
- Gradino di +5 K in ingresso: la potenza scende; il nuovo regime soddisfa il bilancio di reattività
  lineare aD dTf + aM dTm + dRho_Xe + rho_residua = 0.
- Scram: istante e causa del trip, barre inserite, fissione -> 0, potenza -> calore di decadimento ANS.
- Samario e Doppler in sqrt(T) attivi: il regime resta fermo, rho_Sm = -gamma_Pm/nu.
- Rollio: termine idrostatico nel nocciolo = d gEff(r_centro)·(r_uscita - r_ingresso).

Uso: python3 scripts/test_core.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model
from test_neutronics import E_ANS as E, L_ANS as L
from test_gravity import deg, gEff_rif

PKG = "SeaCore.Reactor.Examples"
aD, aM, F_MOD = -2.5e-5, -2.0e-4, 0.026
UA_COMB = 180e6 / 350.0  # W/K
dT_comb = (1 - F_MOD) * 350.0  # salto combustibile-refrigerante a potenza nominale (2.6% va nel refrigerante)
H, H_E = 1.2, 1.4  # altezza attiva, altezza estrapolata (Data.Core)


def main() -> int:
    v = Verifiche()

    print("CoreSteadyState")
    df = run_model(f"{PKG}.CoreSteadyState")
    v.check("n costante = 1", np.max(np.abs(df["nocciolo.n"] - 1)), 1e-9)
    v.check("reattività totale nulla", np.max(np.abs(df["nocciolo.rho_totale"])), 1e-10)
    Q = df["nocciolo.refrigerante.H_flow[2]"] - df["nocciolo.refrigerante.H_flow[1]"]
    v.check("P_termica = m (h_out - h_in) [rel]", np.max(np.abs(Q / df["nocciolo.P_termica"] - 1)), 1e-6)
    Qdir = df["nocciolo.riscaldamentoDiretto[1].Q_flow"]
    v.check("riscaldamento diretto del refrigerante = 2.6% di P [rel]", np.max(np.abs(Qdir / df["nocciolo.P_termica"] / F_MOD - 1)), 1e-12)
    T_r = df["nocciolo.refrigerante.heatPorts[1].T"].iloc[-1]
    v.check("T combustibile - refrigerante = (1 - f_mod) P/UA [K]",
            df["nocciolo.T_combustibile"].iloc[-1] - T_r - (1 - F_MOD) * df["nocciolo.P_termica"].iloc[-1] / UA_COMB, 1e-6)
    print(f"      T ingresso {df['nocciolo.T_ingresso'].iloc[-1] - 273.15:.2f} °C, uscita "
          f"{df['nocciolo.T_uscita'].iloc[-1] - 273.15:.2f} °C, combustibile "
          f"{df['nocciolo.T_combustibile'].iloc[-1] - 273.15:.1f} °C, dp nocciolo "
          f"{df['nocciolo.refrigerante.dp'].iloc[-1] / 1e3:.1f} kPa")

    print("CoreNodes")
    df = run_model(f"{PKG}.CoreNodes")
    nn = 10
    f = df.iloc[-1]
    s = 2 * np.sin(np.pi * H / (2 * H_E))
    F = lambda z: (np.sin(np.pi * (z - H / 2) / H_E) + np.sin(np.pi * H / (2 * H_E))) / s  # potenza cumulata
    dFdz = lambda z: np.pi * np.cos(np.pi * (z - H / 2) / H_E) / (H_E * s)
    P = f["nocciolo.P_termica"]
    zb = np.arange(1, nn + 1) * H / nn
    cum = np.array([f[f"nocciolo.refrigerante.H_flow[{i + 1}]"] - f["nocciolo.refrigerante.H_flow[1]"] for i in range(1, nn + 1)])
    v.check("potenza cumulata nel refrigerante = integrale del coseno [rel]", np.max(np.abs(cum / (P * F(zb)) - 1)), 1e-6)
    forma = np.diff(np.concatenate([[0], F(zb)]))
    Tf = np.array([f[f"nocciolo.combustibile.T[{i}]"] for i in range(1, nn + 1)])
    Tc = np.array([f[f"nocciolo.refrigerante.medium[{i}].T"] for i in range(1, nn + 1)])
    v.check("T combustibile - refrigerante = (1 - f_mod) forma_i P n/UA [K]", np.max(np.abs(Tf - Tc - (1 - F_MOD) * forma * P * nn / UA_COMB)), 1e-4)
    v.check("T refrigerante crescente lungo il nocciolo", float(np.any(np.diff(Tc) <= 0)), 0)
    # profilo continuo con cp medio (T_c lineare nell'entalpia)
    T_in, dTc = f["nocciolo.T_ingresso"], f["nocciolo.T_uscita"] - f["nocciolo.T_ingresso"]
    z = np.linspace(0, H, 2001)
    Tf_cont = T_in + dTc * F(z) + (1 - F_MOD) * P * H * dFdz(z) / UA_COMB
    z_max, k = z[np.argmax(Tf_cont)], int(np.argmax(Tf))
    picco = forma.max() * nn
    print(f"      picco assiale nodale {picco:.3f} (continuo {np.pi * H / H_E / s:.3f}); massimo della T del combustibile: "
          f"nodo {k + 1} ({1000 * (k + 0.5) * H / nn:.0f} mm, {Tf[k] - 273.15:.1f} °C), analitico {1000 * z_max:.0f} mm "
          f"({Tf_cont.max() - 273.15:.1f} °C); T media pesata {f['nocciolo.T_combustibile'] - 273.15:.1f} °C")
    v.check("massimo della T del combustibile nel nodo del massimo analitico [nodi]",
            max(0, abs(z_max - (k + 0.5) * H / nn) - 0.5 * H / nn) / (H / nn), 0)
    # scarto atteso: T_c nodale all'uscita della cella (upwind, circa dTc/(2 nn)) e forma mediata sul nodo
    v.check("T massima del combustibile vs profilo continuo [K]", Tf.max() - Tf_cont.max(), dTc / nn)
    v.check("n costante = 1 (10 nodi)", np.max(np.abs(df["nocciolo.n"] - 1)), 1e-9)

    print("CoreSamarium")
    df = run_model(f"{PKG}.CoreSamarium")
    v.check("con samario e Doppler sqrt(T): n costante = 1", np.max(np.abs(df["nocciolo.n"] - 1)), 1e-9)
    v.check("rho_Sm = -gamma_Pm/nu [rel]", np.max(np.abs(df["nocciolo.samarioPromezio.rho_Sm"] / (-0.0113 / 2.43) - 1)), 1e-8)
    Tf, Tr = df["nocciolo.T_combustibile"].iloc[-1], 568.15 + 350
    v.check("Doppler sqrt(T) nel nocciolo", df["nocciolo.retroazioni.rho_D"].iloc[-1]
            - 2 * aD * np.sqrt(Tr) * (np.sqrt(Tf) - np.sqrt(Tr)), 1e-12)

    print("CoreInletTemperature")
    df = run_model(f"{PKG}.CoreInletTemperature")
    t = df["time"].to_numpy()
    i0 = np.searchsorted(t, 9.9)
    n = df["nocciolo.n"].to_numpy()
    v.check("la potenza scende (n finale < 1)", float(n[-1] >= 1), 0)
    dTin = df["nocciolo.T_ingresso"].iloc[-1] - df["nocciolo.T_ingresso"][i0]
    dTc = df["nocciolo.T_uscita"][i0] - df["nocciolo.T_ingresso"][i0]
    dRhoXe = df["nocciolo.xeno.rho_Xe"].iloc[-1] - df["nocciolo.xeno.rho_Xe"][i0]
    rho_res = df["nocciolo.rho_totale"].iloc[-1]
    # dTf = dTin + (n-1)(dTc + dT_comb); dTm = dTin + (n-1) dTc/2  ->  lineare in (n-1)
    dn = -((aD + aM) * dTin + dRhoXe - rho_res) / (aD * (dTc + dT_comb) + aM * dTc / 2)
    print(f"      n finale simulato {n[-1]:.4f}, previsto dal bilancio lineare {1 + dn:.4f}")
    v.check("n finale vs bilancio di reattività lineare [rel su (1-n)]", (n[-1] - 1 - dn) / dn, 0.02)

    print("CoreScram")
    df = run_model(f"{PKG}.CoreScram")
    t = df["time"].to_numpy()
    v.check("trip a 10 s [s]", df["nocciolo.protezioni.t_trip"].iloc[-1] - 10, 1e-6)
    v.check("causa = 4 (manuale)", df["nocciolo.protezioni.causa"].iloc[-1] - 4, 0)
    v.check("barre inserite", df["nocciolo.barre.z"].iloc[-1], 1e-9)
    v.check("fissione residua a 600 s dopo lo scram", df["nocciolo.n"].iloc[-1], 1e-4)
    q_dec = np.sum(E * np.exp(-L * (t[-1] - 10)))
    q = df["nocciolo.decadimento.q"].iloc[-1]
    print(f"      potenza termica a 600 s: {100 * q:.2f} % (solo decadimento da spegnimento istantaneo: {100 * q_dec:.2f} %)")
    v.check("potenza a 600 s vs decadimento ANS [rel]", q / q_dec - 1, 0.05)
    v.check("potenza termica non negativa", -min(0, df["nocciolo.P_termica"].min()), 0)

    print("CoreRolling")
    df = run_model(f"{PKG}.CoreRolling")
    t = df["time"].to_numpy()
    m = dict(phiA=20 * deg, phiT=10, thA=5 * deg, thT=7, azA=1, azT=8)
    ra, rb = np.array([0, 0, -4.0]), np.array([0, 0, -2.8])
    sel = (t > 0.01) & (t < t[-1] - 0.01)
    d = df["nocciolo.refrigerante.medium[1].d"].to_numpy()
    dpg = (df["nocciolo.refrigerante.dp_gravita[1]"] + df["nocciolo.refrigerante.dp_gravita[2]"]).to_numpy()
    rif = np.array([d[i] * gEff_rif(t[i], (ra + rb) / 2, **m) @ (rb - ra) for i in np.where(sel)[0]])
    v.check("idrostatica nel nocciolo = d gEff(centro)·Δr [Pa]", np.max(np.abs(dpg[sel] - rif)), 1.0)
    print(f"      termine idrostatico: medio {rif.mean() / 1e3:.2f} kPa, escursione {np.ptp(rif) / 1e3:.2f} kPa; "
          f"variazione di n: {np.ptp(df['nocciolo.n']):.2e} (portata imposta: nessun effetto sulla potenza)")

    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
