#!/usr/bin/env python3
"""Valida la neutronica del reattore contro soluzioni esatte.

- CineticaPuntiforme (6 e 1 gruppi): sistema lineare a reattività costante, x(t) = V exp(D t) V^-1 x0.
- CaloreDecadimento: dopo lo spegnimento q(t) = sum(E_j exp(-lambda_j t)).
- XenoIodio: equilibrio in forma chiusa e soluzione di Bateman dopo lo spegnimento.

Uso: python3 scripts/test_neutronics.py
"""
import sys

import numpy as np
from sim import Verifiche, run_model

PKG = "SeaCore.Reactor.Examples"
BETA = 0.0065
LAMBDA_GEN = 2e-5
A6 = np.array([0.033, 0.219, 0.196, 0.395, 0.115, 0.042])
L6 = np.array([0.0124, 0.0305, 0.111, 0.301, 1.14, 3.01])
A1, L1 = np.array([1.0]), np.array([0.07672])
# ANS-1973, 11 gruppi (Data.ANS73_11groups): q(t) = sum E_j exp(-L_j t) dopo uno spegnimento istantaneo da regime
E_ANS = np.array([2.99e-3, 8.25e-3, 1.55e-2, 1.935e-2, 1.165e-2, 6.45e-3, 2.31e-3, 1.64e-3, 8.5e-4, 4.3e-4, 5.7e-4])
L_ANS = np.array([1.772, 0.5774, 6.743e-2, 6.214e-3, 4.739e-4, 4.81e-5, 5.344e-6, 5.726e-7, 1.036e-7, 2.959e-8,
                  7.585e-10])
# Xeno e samario (Data.Xenon, Data.Samarium)
gI, gX, nu, Sf, sX, phi = 0.0639, 0.00237, 2.43, 5.0, 2.65e-22, 3e17
lI, lX = np.log(2) / (6.57 * 3600), np.log(2) / (9.14 * 3600)
gP, lP, sS = 0.0113, np.log(2) / (53.1 * 3600), 4.08e-24


def decadimento_ans(t):
    """Frazione di potenza di decadimento t secondi dopo uno spegnimento istantaneo da regime."""
    return np.array([np.sum(E_ANS * np.exp(-L_ANS * tt)) for tt in np.atleast_1d(t)])


def xeno_equilibrio(f=1.0):
    """(I, X, rho_Xe) di equilibrio al flusso f*phi."""
    I = gI * Sf * f * phi / lI
    X = (gI + gX) * Sf * f * phi / (lX + sX * f * phi)
    return I, X, -sX * X / (nu * Sf)


def xeno_dopo_spegnimento(ts):
    """X(t) dopo lo spegnimento dall'equilibrio a piena potenza (Bateman)."""
    I0, X0, _ = xeno_equilibrio()
    return X0 * np.exp(-lX * ts) + lI * I0 / (lX - lI) * (np.exp(-lI * ts) - np.exp(-lX * ts))


def samario_equilibrio():
    """(Pm, Sm) di equilibrio a piena potenza; rho_Sm,eq = -gamma_Pm/nu, indipendente dal flusso."""
    return gP * Sf * phi / lP, gP * Sf / sS


def samario_dopo_spegnimento(ts):
    """Sm(t) dopo lo spegnimento: tutto il Pm-149 decade in Sm-149."""
    Pm0, Sm0 = samario_equilibrio()
    return Sm0 + Pm0 * (1 - np.exp(-lP * ts))


def samario_nocciolo_pulito(t):
    """Sm(t) all'avvio a piena potenza da nocciolo pulito (Pm = Sm = 0)."""
    q, a_S = gP * Sf * phi, sS * phi
    return q / a_S * (1 - np.exp(-a_S * t)) - q / (a_S - lP) * (np.exp(-lP * t) - np.exp(-a_S * t))


def cinetica_esatta(t, rho, a, lam, beta=BETA, Lambda=LAMBDA_GEN):
    """n(t) per un gradino di rho a t=0 partendo dall'equilibrio n = c_i = 1 (beta e Lambda: di default quelli della
    libreria; test_crosscheck_tandem.py passa quelli dell'E-SMR)."""
    g = len(a)
    A = np.zeros((g + 1, g + 1))
    A[0, 0] = (rho - beta) / Lambda
    A[0, 1:] = beta * a / Lambda
    A[1:, 0] = lam
    A[1:, 1:] = -np.diag(lam)
    x0 = np.ones(g + 1)
    # Decomposizione agli autovalori (expm di scipy va in overflow su matrici così rigide)
    D, V = np.linalg.eig(A)
    w0 = np.linalg.solve(V, x0)
    n = np.array([(V[0, :] * np.exp(D * tt)) @ w0 for tt in t]).real
    return n, 1 / max(D.real)


def main() -> int:
    v = Verifiche()

    print("TestKinetics")
    df = run_model(f"{PKG}.TestKinetics")
    t = df["time"].to_numpy()
    prima, dopo = t < 0.999, t > 1.001
    for nome, rho_dollari, a, lam in (("k6p", 0.1, A6, L6), ("k1p", 0.1, A1, L1),
                                      ("k6n", -0.5, A6, L6), ("k1n", -0.5, A1, L1)):
        rho = rho_dollari * BETA
        n = df[f"{nome}.n"].to_numpy()
        v.check(f"{nome}: n = 1 prima del gradino", np.max(np.abs(n[prima] - 1)), 1e-10)
        n_rif, periodo = cinetica_esatta(t[dopo] - 1, rho, a, lam)
        v.check(f"{nome} ({rho_dollari:+g} $): n(t) vs soluzione esatta [rel]", np.max(np.abs(n[dopo] / n_rif - 1)), 1e-5)
        salto = BETA / (BETA - rho)
        i = np.argmin(np.abs(t - 1.01))  # dopo ~500 tempi di generazione
        print(f"      salto pronto approssimato {salto:.4f}, simulato {n[i]:.4f}; periodo stabile {periodo:.2f} s")

    print("TestDecayHeat")
    df = run_model(f"{PKG}.TestDecayHeat")
    t, q = df["time"].to_numpy(), df["dec.q"].to_numpy()
    v.check("q = 1 a regime prima dello spegnimento", np.max(np.abs(q[t < 9.9] - 1)), 1e-10)
    sel = t > 10.001
    q_rif = decadimento_ans(t[sel] - 10)
    v.check("q(t) dopo lo spegnimento vs somma di esponenziali [rel]", np.max(np.abs(q[sel] / q_rif - 1)), 1e-5)
    for ore in (1, 24):
        i = np.argmin(np.abs(t - 10 - 3600 * ore))
        print(f"      potenza residua a {ore:>2} h: {100 * q[i]:.2f} %")

    print("TestXenon")
    I0, X0, rho0 = xeno_equilibrio()
    df = run_model(f"{PKG}.TestXenon")
    t = df["time"].to_numpy()
    v.check("rho_Xe di equilibrio [rel]", df["xe.rho_Xe"].iloc[0] / rho0 - 1, 1e-8)
    print(f"      rho_Xe equilibrio: {rho0 * 1e5:.0f} pcm")
    sel = t > 36000.5
    ts = t[sel] - 36000
    X_rif = xeno_dopo_spegnimento(ts)
    v.check("X(t) dopo lo spegnimento vs Bateman [rel]", np.max(np.abs(df["xe.X"].to_numpy()[sel] / X_rif - 1)), 1e-5)
    # tempo del picco: massimo della soluzione di Bateman su griglia fine (1 s)
    tf = np.arange(0, 48 * 3600.0, 1.0)
    t_picco = tf[np.argmax(xeno_dopo_spegnimento(tf))]
    t_picco_sim = ts[np.argmax(df["xe.X"].to_numpy()[sel])]
    v.check("tempo del picco di xeno [s]", t_picco_sim - t_picco, 60)
    rho_picco = df["xe.rho_Xe"].to_numpy()[sel].min()
    print(f"      picco dopo {t_picco / 3600:.1f} h, rho_Xe al picco {rho_picco * 1e5:.0f} pcm")

    print("TestXenonQuasiStatic")
    df = run_model(f"{PKG}.TestXenonQuasiStatic")
    phi_t = phi * df["n.y"].to_numpy()
    rho_eq = -(gI + gX) / nu * sX * phi_t / (lX + sX * phi_t)
    v.check("rho_Xe = equilibrio a ogni istante [rel]", np.max(np.abs(df["xe.rho_Xe"].to_numpy() / rho_eq - 1)), 1e-9)
    print(f"      rho_Xe da {rho_eq[0] * 1e5:.0f} pcm (20 %) a {rho_eq[-1] * 1e5:.0f} pcm (100 %)")

    print("TestSamarium")
    Pm0, Sm0 = samario_equilibrio()
    df = run_model(f"{PKG}.TestSamarium")
    t = df["time"].to_numpy()
    rhoS = df["sm.rho_Sm"].to_numpy()
    v.check("rho_Sm di equilibrio = -gamma_Pm/nu [rel]", np.max(np.abs(rhoS[t < 179999] / (-gP / nu) - 1)), 1e-8)
    sel = t > 180000.5
    ts = t[sel] - 180000
    Sm_rif = samario_dopo_spegnimento(ts)
    v.check("Sm(t) dopo lo spegnimento vs soluzione esatta [rel]", np.max(np.abs(df["sm.Sm"].to_numpy()[sel] / Sm_rif - 1)), 1e-6)
    rho_fin = -sS * (Sm0 + Pm0) / (nu * Sf)
    v.check("rho_Sm finale = -gamma/nu (1 + sigma phi/lambda) [rel]", rhoS[-1] / rho_fin - 1, 1e-3)
    Sm_pulito = samario_nocciolo_pulito(t)
    v.check("Sm(t) da nocciolo pulito vs soluzione esatta [rel a Sm_eq]",
            np.max(np.abs(df["smPulito.Sm"].to_numpy() - Sm_pulito)) / Sm0, 1e-6)
    print(f"      rho_Sm equilibrio {-gP / nu * 1e5:.0f} pcm; dopo lo spegnimento {rhoS[-1] * 1e5:.0f} pcm "
          f"(limite {rho_fin * 1e5:.0f}); nocciolo pulito al 95 % dell'equilibrio dopo "
          f"{t[np.argmax(df['smPulito.Sm'].to_numpy() > 0.95 * Sm0)] / 86400:.1f} giorni")

    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
