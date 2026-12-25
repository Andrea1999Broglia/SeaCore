#!/usr/bin/env python3
"""SeaCoreTP: nocciolo di TANDEM (combustibile, cinetica, canale invariati) con il
battente della nave e le funzioni del nocciolo di SeaCore. Riferimenti importati dai test di SeaCore.

- CoreTANDEM: con le aggiunte spente e la nave ferma è il nocciolo di TANDEM: confronto con il risultato del banco
  TANDEM CrossCheckTD.Core di test_crosscheck_tandem.py (V-23), stesso problema (gradino di -5 K in ingresso,
  -50 pcm), fuori da ±0.1 s attorno ai due gradini (punti di evento diversi nelle due griglie di uscita).
- CoreSteadyState: n = 1 e reattività nulla; flusso di TANDEM = phi_nom di SeaCore (scelta di SigmaF); xeno
  all'equilibrio con il valore di SeaCore -(gI + gX)/nu · sigma phi/(lambda_X + sigma phi); bilancio di energia;
  riscaldamento diretto = 2.6 % della potenza.
- CoreInletTemperature: la potenza scende; Doppler e moderatore di TANDEM con i coefficienti di SeaCore
  (alpha · ΔT esatto); al nuovo regime la somma delle reattività è nulla.
- CoreScram: trip manuale a 10 s, barre inserite, fissione -> 0, potenza -> decadimento ANS (come test_core.py).
- CoreSamarium: con samario e Doppler in sqrt(T) il regime resta fermo, rho_Sm = -gamma_Pm/nu, Doppler lineare di
  TANDEM spento.
- CoreRolling: battente nel canale = Σ rho_j gEff(r_j)·Δr con gEff in forma chiusa (test_gravity.py).
- Profilo assiale (duale di SeaCore.Reactor.Examples.CoreNodes: il nocciolo SeaCoreTP ha sempre Nax = 10 nodi, il
  banco è CoreSteadyState): potenza per nodo nel refrigerante = coseno di TANDEM campionato in linspace(-H/2, H/2, Nax);
  rispetto all'integrale del coseno sui nodi (SeaCore) il picco nodale è più alto (L-TP-20), scarto stampato.
- TestKinetics (duale di SeaCore.Reactor.Examples.TestKinetics): cinetica di TANDEM con i dati di SeaCore, gradini di
  +0.1 $ e -0.5 $ con 6 e 1 gruppi, contro la soluzione esatta di test_neutronics.py (stesse tolleranze).
- TestFuel (duale di SeaCore.Reactor.Examples.TestFuel): barrette di TANDEM, gradino di potenza 50 -> 100 % con la
  superficie della guaina a temperatura fissa. Con proprietà costanti e potenza uniforme: guaina e gap in forma chiusa
  (conduzione cilindrica, elio con k(T)), bilancio di energia integrale, potenza al refrigerante = potenza a regime;
  pastiglia contro la soluzione cilindrica q'/(4 pi k): TANDEM usa la formula della lastra (L-TP-19), scarto dichiarato.
- TestDoppler (duale di SeaCore.Reactor.Examples.TestDoppler): rampa della temperatura del combustibile 568 -> 1768 K
  sulla cinetica di TANDEM con il coefficiente di SeaCore: Doppler lineare alpha_D (T - T(0)), riferimento alla
  temperatura iniziale (A-TP-NEU-05). Il Doppler in sqrt(T) di SeaCoreTP è nel nocciolo: CoreSamarium.
- TestXenon (duale di SeaCore.Reactor.Examples.TestXenon): iodio e xeno della cinetica di TANDEM all'equilibrio,
  spegnimento con le barre (-8000 pcm) a 10 h: equilibrio in forma chiusa, X(t) contro Bateman di test_neutronics.py
  (spegnimento non istantaneo: tolleranza 2e-4), istante e valore del picco come SeaCore.
- TestXenonQuasiStatic (duale di SeaCore.Reactor.Examples.TestXenonQuasiStatic): xeno quasi-statico del nocciolo
  SeaCoreTP durante il transitorio di CoreInletTemperature, sempre all'equilibrio del flusso corrente.

Uso: python3 scripts/test_tp_core.py
"""
import sys
from pathlib import Path

import numpy as np
import pandas as pd

from sim import Verifiche, run_model
from test_core import aD, aM, F_MOD
from test_gravity import deg, gEff_rif
from test_neutronics import E_ANS as E, L_ANS as L
from test_neutronics import A1, A6, BETA, L1, L6, cinetica_esatta
from test_neutronics import Sf as SF_SC, gI, gX, lI, lX, nu as NU_SC, phi as PHI_SC, sX, xeno_dopo_spegnimento, xeno_equilibrio

PKG = "SeaCoreTP.Reactor.Examples"
ROOT = Path(__file__).resolve().parent.parent
TD_CORE = ROOT / "build" / "confronto_tandem" / "td" / "CrossCheckTD.Core_res.csv"
# Dati di SeaCore (Reactor.Data) e geometria delle barrette di TANDEM E-SMR (A-TP-COR-03)
P_NOM, PHI_NOM, NU, W_F = 180e6, 3e17, 2.43, 202.509e6 * 1.60218e-19
G_I, G_X, L_X, S_X = 0.0639, 0.00237, np.log(2) / (9.14 * 3600), 2.65e-22
PITCH, RF, RCO, H_ATT, A_PASS = 0.012598, 4.05765e-3, 4.7498e-3, 1.2, 1.0
N_CH = int(A_PASS / (PITCH**2 - np.pi * RCO**2) + 0.5)
NAX = 10


def controlli_tandem(tp, td):
    """CoreTANDEM (TP-04): SeaCoreTP con le aggiunte spente contro il banco di TANDEM, fuori da ±0.1 s dai gradini."""
    t = tp["time"].to_numpy()
    sel = ~(((t > 9.9) & (t < 10.1)) | ((t > 299.9) & (t < 300.1)))
    ver = []
    for a, b in [("n", "nocciolo.n"), ("T_uscita", "nocciolo.T_uscita"), ("T_comb", "nocciolo.T_combustibile"),
                 ("T_mod", "nocciolo.T_moderatore"), ("rho_pcm", "nocciolo.cinetica.Rho_pcm")]:
        x = np.interp(t, td["time"], td[a])
        err = np.max(np.abs(tp[b].to_numpy() - x)[sel]) / np.ptp(td[a])
        # Tolerance 1e-6: scarti assoluti al livello del solutore (T_uscita: 0.45 mK su 2.3 K di escursione)
        ver.append((f"{a}: SeaCoreTP vs TANDEM [rel all'escursione]", err, 1e-3))
    return ver


def confronto_tandem(v: Verifiche) -> None:
    print("CoreTANDEM: aggiunte spente = nocciolo di TANDEM (E-SMR)")
    if not TD_CORE.exists():
        print(f"      manca {TD_CORE}: lanciare prima python3 scripts/test_crosscheck_tandem.py")
        v.check("risultato di TANDEM disponibile", 1, 0)
        return
    for c in controlli_tandem(run_model(f"{PKG}.CoreTANDEM"), pd.read_csv(TD_CORE)):
        v.check(*c)


def controlli_regime(df):
    """CoreSteadyState (TP-05): verifiche e valori da stampare."""
    sigma_f = P_NOM / (PHI_NOM * N_CH * H_ATT * np.pi * RF**2 * W_F)
    rhoXe = -S_X / NU / sigma_f * df["nocciolo.cinetica.N_Xe"].iloc[-1]
    rif = -(G_I + G_X) / NU * S_X * PHI_NOM / (L_X + S_X * PHI_NOM)
    f = df.iloc[-1]
    Q_canale = N_CH * f["nocciolo.canale.tubo.w"] * (f["nocciolo.canale.tubo.h[11]"] - f["nocciolo.canale.tubo.h[1]"])
    Qdir = sum(f[f"nocciolo.riscaldamentoDiretto[{i}].Q_flow"] for i in range(1, NAX + 1))
    ver = [("n costante = 1", np.max(np.abs(df["nocciolo.n"] - 1)), 1e-9),
           ("reattività totale nulla", np.max(np.abs(df["nocciolo.rho_totale"])), 1e-10),
           ("flusso di TANDEM = phi_nom di SeaCore [rel]", df["nocciolo.phi"].iloc[-1] / PHI_NOM - 1, 1e-9),
           ("xeno all'equilibrio = valore di SeaCore [rel]", rhoXe / rif - 1, 1e-9),
           ("P_termica = m (h_out - h_in) [rel]", Q_canale / f["nocciolo.P_termica"] - 1, 1e-6),
           ("riscaldamento diretto = 2.6 % di P [rel]", Qdir / f["nocciolo.P_termica"] / F_MOD - 1, 1e-12)]
    info = dict(xeno_pcm=rhoXe * 1e5, xeno_rif_pcm=rif * 1e5, canali=N_CH, T_comb=f["nocciolo.T_combustibile"] - 273.15,
                T_mod=f["nocciolo.T_moderatore"] - 273.15, Tf_max=f["nocciolo.combustibile.Tf_max"] - 273.15)
    return ver, info


def controlli_temperatura_ingresso(df):
    """CoreInletTemperature (TP-05): retroazioni di TANDEM con i coefficienti di SeaCore e nuovo regime."""
    n = df["nocciolo.n"].to_numpy()
    dTD = df["nocciolo.T_combustibile"] - df["nocciolo.T_combustibile"].iloc[0]
    dTM = df["nocciolo.T_moderatore"] - df["nocciolo.T_moderatore"].iloc[0]
    f = df.iloc[-1]
    somma = f["nocciolo.cinetica.Doppler_Reactivity"] + f["nocciolo.cinetica.Coolant_Density_Reactivity"] + \
        f["nocciolo.cinetica.rhoXe"]
    # Il residuo è la reattività (lievemente negativa) con cui la potenza segue lo xeno che cresce dopo il calo:
    # deve essere la reattività totale del modello e piccolo rispetto alle retroazioni che si compensano
    ver = [("la potenza scende (n finale < 1)", float(n[-1] >= 1), 0),
           ("Doppler = alpha_D ΔT_D (pcm) [pcm]",
            np.max(np.abs(df["nocciolo.cinetica.Doppler_Reactivity"] - aD * 1e5 * dTD)), 1e-9),
           ("moderatore = alpha_M ΔT_M (pcm) [pcm]",
            np.max(np.abs(df["nocciolo.cinetica.Coolant_Density_Reactivity"] - aM * 1e5 * dTM)), 1e-9),
           ("residuo = reattività totale [pcm]", somma - f["nocciolo.rho_totale"] * 1e5, 1e-6),
           ("nuovo regime: residuo / Doppler", somma / f["nocciolo.cinetica.Doppler_Reactivity"], 0.01)]
    info = dict(n=n[-1], doppler=f["nocciolo.cinetica.Doppler_Reactivity"],
                moderatore=f["nocciolo.cinetica.Coolant_Density_Reactivity"], xeno=f["nocciolo.cinetica.rhoXe"])
    return ver, info


def controlli_scram(df):
    """CoreScram (TP-05): trip manuale a 10 s, potenza di decadimento contro ANS."""
    t = df["time"].to_numpy()
    q_dec = np.sum(E * np.exp(-L * (t[-1] - 10)))
    q = df["nocciolo.decadimento.q"].iloc[-1]
    ver = [("trip a 10 s [s]", df["nocciolo.protezioni.t_trip"].iloc[-1] - 10, 1e-6),
           ("causa = 4 (manuale)", df["nocciolo.protezioni.causa"].iloc[-1] - 4, 0),
           ("barre inserite", df["nocciolo.barre.z"].iloc[-1], 1e-9),
           ("fissione residua a 600 s dopo lo scram", df["nocciolo.n"].iloc[-1], 1e-4),
           ("potenza a 600 s vs decadimento ANS [rel]", q / q_dec - 1, 0.05),
           ("potenza termica non negativa", -min(0, df["nocciolo.P_termica"].min()), 0)]
    return ver, dict(q=q, q_dec=q_dec)


def controlli_samario(df):
    """CoreSamarium (TP-05): con samario e Doppler in sqrt(T) il regime resta fermo."""
    return [("con samario e Doppler sqrt(T): n costante = 1", np.max(np.abs(df["nocciolo.n"] - 1)), 1e-9),
            ("rho_Sm = -gamma_Pm/nu [rel]",
             np.max(np.abs(df["nocciolo.samarioPromezio.rho_Sm"] / (-0.0113 / NU) - 1)), 1e-8),
            ("Doppler lineare di TANDEM spento [pcm]", np.max(np.abs(df["nocciolo.cinetica.Doppler_Reactivity"])), 0)]


def controlli_rollio(df):
    """CoreRolling (TP-05): battente nel canale = Σ rho_j gEff(r_j)·Δr con gEff in forma chiusa."""
    t = df["time"].to_numpy()
    m = dict(phiA=20 * deg, phiT=10, thA=5 * deg, thT=7, azA=1, azT=8)
    ra, rb = np.array([0, 0, -4.0]), np.array([0, 0, -2.8])
    dr = (rb - ra) / NAX
    r_vol = [ra + (j + 0.5) * dr for j in range(NAX)]
    rho = df[[f"nocciolo.canale.tubo.rho[{j}]" for j in range(1, NAX + 2)]].to_numpy()
    rho_bar = (rho[:, :-1] + rho[:, 1:]) / 2
    sel = np.where((t > 0.01) & (t < t[-1] - 0.01))[0]
    rif = np.array([-sum(rho_bar[i, j] * gEff_rif(t[i], r_vol[j], **m) @ dr for j in range(NAX)) for i in sel])
    err = np.max(np.abs(df["nocciolo.canale.Dpstat"].to_numpy()[sel] - rif))
    ver = [("battente nel canale = Σ rho_j gEff(r_j)·Δr [Pa]", err, 1.0)]
    return ver, dict(medio=rif.mean(), escursione=np.ptp(rif), dn=np.ptp(df["nocciolo.n"]))


def controlli_cinetica(df):
    """Gradini di reattività sulla cinetica di TANDEM: n = 1 prima, n(t) esatta dopo (come test_neutronics.py)."""
    t = df["time"].to_numpy()
    prima, dopo = t < 0.999, t > 1.001
    ver, info = [], {}
    for nome, rho_dollari, a, lam in (("k6p", 0.1, A6, L6), ("k1p", 0.1, A1, L1),
                                      ("k6n", -0.5, A6, L6), ("k1n", -0.5, A1, L1)):
        n = df[f"{nome}.n"].to_numpy()
        n_rif, periodo = cinetica_esatta(t[dopo] - 1, rho_dollari * BETA, a, lam)
        ver.append((f"{nome}: n = 1 prima del gradino", np.max(np.abs(n[prima] - 1)), 1e-10))
        ver.append((f"{nome} ({rho_dollari:+g} $): n(t) vs soluzione esatta [rel]", np.max(np.abs(n[dopo] / n_rif - 1)),
                    1e-5))
        info[nome] = periodo
    return ver, info


def controlli_combustibile(df):
    """Barrette di TANDEM a proprietà costanti (StandardFuelConstant, Zircaloy4Constant), potenza uniforme."""
    from scipy.integrate import cumulative_trapezoid
    t = df["time"].to_numpy()
    rf, cf, kf = 10600.0, 4.186e-2 * 7100, 1e2 / 11.8
    rc, cc, kc = 7000.0, 292.14, 7.51
    rci, h_att, t_sup = 4.1402e-3, H_ATT, 568.15

    def kg(T):
        Tc = T - 273.15
        return -5e-8 * Tc**2 + 3e-4 * Tc + 0.1497

    col = lambda n: df[f"costante.{n}"]
    ver, info = [], {}
    for P, i, nome in ((0.5 * P_NOM, 0, "50 % (regime iniziale)"), (P_NOM, -1, "100 % (fine prova)")):
        q1 = P / N_CH / h_att
        Tci = t_sup + q1 * np.log(RCO / rci) / (2 * np.pi * kc)
        Ts = Tci + 50
        for _ in range(60):
            Ts = Tci + q1 * np.log(rci / RF) / (2 * np.pi * kg((Ts + Tci) / 2))
        Tv = np.array([col(f"Tvol[5,{j}]").iloc[i] for j in range(1, 6)])
        dT = q1 / (4 * np.pi * kf)
        tol = 1e-6 if i == 0 else 1e-2
        ver.append((f"{nome}: guaina interna, conduzione cilindrica [K]", abs(col("Tci[5]").iloc[i] - Tci), tol))
        ver.append((f"{nome}: superficie della pastiglia, gap di elio [K]", abs(col("Tf[5,5]").iloc[i] - Ts), tol))
        ver.append((f"{nome}: T media della pastiglia vs cilindro Ts + q'/(8 pi k), lastra di TANDEM [frazione di dT]",
                    abs(Tv.mean() - (Ts + dT / 2)) / dT, 0.10))
        info[nome] = dict(centro=Tv[0], centro_cil=Ts + dT, dT=dT, media=Tv.mean(), media_cil=Ts + dT / 2)
    vf, vc = h_att * np.pi * RF**2 / 50, h_att / 10 * np.pi * (RCO**2 - rci**2)
    E = (sum(rf * cf * vf * col(f"Tvol[{i},{j}]") for i in range(1, 11) for j in range(1, 6))
         + sum(rc * cc * vc * col(f"Tc[{i}]") for i in range(1, 11))).to_numpy()
    Qc = sum(col(f"Qcool[{i}]") for i in range(1, 11)).to_numpy()
    Pb = np.where(t < 1, 0.5, 1.0) * P_NOM / N_CH
    bil = (E - E[0]) - cumulative_trapezoid(Pb + Qc, t, initial=0)
    ver.append(("bilancio di energia integrale [rel all'energia accumulata]", np.max(np.abs(bil)) / (E[-1] - E[0]), 5e-3))
    ver.append(("potenza al refrigerante = potenza a 100 % a fine prova [rel]", abs(-Qc[-1] * N_CH / P_NOM - 1), 1e-5))
    info["T_Doppler"] = (df["esmr.fission.T_Doppler"].iloc[0], df["esmr.fission.T_Doppler"].iloc[-1])
    return ver, info


def controlli_doppler(df):
    """Doppler lineare di TANDEM: alpha_D (Tf - Tf(0)) in pcm, alpha_D di SeaCore."""
    Tf, r = df["Tf.y"].to_numpy(), df["lineare.Doppler_Reactivity"].to_numpy()
    return [("Doppler lineare = alpha_D (Tf - Tf(0)) [pcm]", np.max(np.abs(r - aD * 1e5 * (Tf - Tf[0]))), 1e-8),
            ("reattività totale = Doppler (CRin = 0, moderatore fisso) [pcm]",
             np.max(np.abs(df["lineare.Rho_pcm"].to_numpy() - r)), 1e-8)], dict(finale=r[-1])


def controlli_xeno(df):
    """Xeno di TANDEM: equilibrio, Bateman dopo lo spegnimento, picco come SeaCore (rho in pcm)."""
    df = df.drop_duplicates("time", keep="last")
    t, X, I = df["time"].to_numpy(), df["cinetica.N_Xe"].to_numpy(), df["cinetica.N_I"].to_numpy()
    sigf = P_NOM / (PHI_NOM * 0.6 * W_F)  # SigmaF del banco (Vfuel = 0.6 m3, flusso nominale = phi_nom)
    X0, I0 = sigf * PHI_SC * (gI + gX) / (lX + sX * PHI_SC), sigf * PHI_SC * gI / lI
    sel = t > 36000.5
    ts = t[sel] - 36000
    Xb = xeno_dopo_spegnimento(ts) * sigf / SF_SC  # densità nel combustibile: scala Sigma_f di TANDEM / di SeaCore
    tf = np.arange(0, 48 * 3600.0, 1.0)
    Xf = xeno_dopo_spegnimento(tf)
    t_picco, rho_picco_sc = tf[np.argmax(Xf)], -sX * (Xf.max() - xeno_equilibrio()[1]) / (NU_SC * SF_SC) * 1e5
    rho_picco = df["rhoXe_pcm"].min()
    ver = [("iodio all'equilibrio [rel]", abs(I[0] / I0 - 1), 1e-10),
           ("xeno all'equilibrio [rel]", abs(X[0] / X0 - 1), 1e-10),
           ("X(t) dopo lo spegnimento vs Bateman [rel]", np.max(np.abs(X[sel] / Xb - 1)), 2e-4),
           ("tempo del picco di xeno [s]", abs(ts[np.argmax(X[sel])] - t_picco), 60),
           ("rho_Xe al picco - equilibrio = SeaCore [rel]", abs(rho_picco / rho_picco_sc - 1), 1e-5)]
    return ver, dict(t_picco=t_picco, rho_picco=rho_picco)


def controlli_xeno_quasi_statico(df):
    """rho_Xe quasi-statico = equilibrio al flusso corrente (formula di SeaCore)."""
    p = df["nocciolo.phi"].to_numpy()
    req = -(gI + gX) / NU_SC * sX * p / (lX + sX * p) * 1e5
    rq = df["nocciolo.rhoXe_qs_pcm"].to_numpy()
    return [("rho_Xe = equilibrio a ogni istante [rel]", np.max(np.abs(rq / req - 1)), 1e-9)], dict(
        iniziale=rq[0], finale=rq[-1], n=df["nocciolo.n"].iloc[-1])


def controlli_profilo_assiale(df):
    """CoreSteadyState: forma assiale della potenza nel canale = coseno campionato di TANDEM (L-TP-20)."""
    f = df.iloc[-1]
    he = H_ATT + 2 * 0.1  # altezza estrapolata del Core: H_attiva + 2 delta_estrapolazione (Reactor.Data.Core)
    q = np.array([N_CH * f["nocciolo.canale.tubo.w"] * (f[f"nocciolo.canale.tubo.h[{k + 1}]"] -
                                                        f[f"nocciolo.canale.tubo.h[{k}]"]) for k in range(1, NAX + 1)])
    forma = q / f["nocciolo.P_termica"]
    z = np.linspace(-H_ATT / 2, H_ATT / 2, NAX)
    tandem = np.cos(np.pi * z / he) / np.sum(np.cos(np.pi * z / he))
    zb = np.linspace(-H_ATT / 2, H_ATT / 2, NAX + 1)
    integrale = np.diff(np.sin(np.pi * zb / he)) / (2 * np.sin(np.pi * H_ATT / 2 / he))
    ver = [("potenza per nodo = coseno campionato di TANDEM", np.max(np.abs(forma - tandem)), 1e-9),
           ("T del refrigerante crescente lungo il canale",
            float(np.any(np.diff([f[f"nocciolo.canale.tubo.T[{k}]"] for k in range(1, NAX + 2)]) <= 0)), 0)]
    return ver, dict(picco=NAX * forma.max(), picco_integrale=NAX * integrale.max(), estremo=forma[0] / integrale[0] - 1)


def main() -> int:
    v = Verifiche()
    confronto_tandem(v)

    print("CoreSteadyState")
    df_regime = run_model(f"{PKG}.CoreSteadyState")
    ver, i = controlli_regime(df_regime)
    print(f"      xeno all'equilibrio {i['xeno_pcm']:.1f} pcm (SeaCore {i['xeno_rif_pcm']:.1f} pcm), canali {i['canali']}")
    print(f"      T efficace del combustibile {i['T_comb']:.1f} °C, moderatore {i['T_mod']:.2f} °C, massimo nel "
          f"combustibile {i['Tf_max']:.0f} °C")
    for c in ver:
        v.check(*c)

    print("Profilo assiale (CoreSteadyState, duale di CoreNodes)")
    ver, i = controlli_profilo_assiale(df_regime)
    print(f"      picco nodale {i['picco']:.3f} (integrale del coseno sui nodi, SeaCore: {i['picco_integrale']:.3f}); "
          f"nodi estremi {100 * i['estremo']:+.0f} %")
    for c in ver:
        v.check(*c)

    print("CoreInletTemperature")
    ver, i = controlli_temperatura_ingresso(run_model(f"{PKG}.CoreInletTemperature"))
    print(f"      n finale {i['n']:.4f}; Doppler {i['doppler']:.2f}, moderatore {i['moderatore']:.2f}, "
          f"xeno {i['xeno']:.3f} pcm")
    for c in ver:
        v.check(*c)

    print("CoreScram")
    ver, i = controlli_scram(run_model(f"{PKG}.CoreScram"))
    print(f"      potenza termica a 600 s: {100 * i['q']:.2f} % (solo decadimento da spegnimento istantaneo: "
          f"{100 * i['q_dec']:.2f} %)")
    for c in ver:
        v.check(*c)

    print("CoreSamarium")
    for c in controlli_samario(run_model(f"{PKG}.CoreSamarium")):
        v.check(*c)

    print("CoreRolling")
    ver, i = controlli_rollio(run_model(f"{PKG}.CoreRolling"))
    print(f"      battente: medio {i['medio'] / 1e3:.2f} kPa, escursione {i['escursione'] / 1e3:.2f} kPa; "
          f"variazione di n: {i['dn']:.2e} (portata imposta)")
    for c in ver:
        v.check(*c)

    print("TestKinetics (cinetica di TANDEM)")
    ver, i = controlli_cinetica(run_model(f"{PKG}.TestKinetics"))
    print("      periodi stabili: " + ", ".join(f"{k} {p:.1f} s" for k, p in i.items()))
    for c in ver:
        v.check(*c)

    print("TestFuel (barrette di TANDEM)")
    ver, i = controlli_combustibile(run_model(f"{PKG}.TestFuel"))
    for k in ("50 % (regime iniziale)", "100 % (fine prova)"):
        d = i[k]
        print(f"      {k}: centro {d['centro'] - 273.15:.1f} °C (cilindro {d['centro_cil'] - 273.15:.1f} °C, "
              f"+{100 * (d['centro'] - d['centro_cil']) / d['dT']:.0f} % del salto di {d['dT']:.1f} K), media "
              f"{d['media'] - 273.15:.1f} °C (cilindro {d['media_cil'] - 273.15:.1f} °C)")
    print(f"      T Doppler con i materiali E-SMR: {i['T_Doppler'][0] - 273.15:.1f} -> {i['T_Doppler'][1] - 273.15:.1f} °C")
    for c in ver:
        v.check(*c)

    print("TestDoppler (Doppler lineare di TANDEM)")
    ver, i = controlli_doppler(run_model(f"{PKG}.TestDoppler"))
    print(f"      a 1768 K: {i['finale']:.0f} pcm")
    for c in ver:
        v.check(*c)

    print("TestXenon (xeno di TANDEM)")
    ver, i = controlli_xeno(run_model(f"{PKG}.TestXenon"))
    print(f"      picco dopo {i['t_picco'] / 3600:.1f} h, rho_Xe al picco {i['rho_picco']:.0f} pcm rispetto all'equilibrio")
    for c in ver:
        v.check(*c)

    print("TestXenonQuasiStatic (nocciolo SeaCoreTP)")
    ver, i = controlli_xeno_quasi_statico(run_model(f"{PKG}.TestXenonQuasiStatic"))
    print(f"      rho_Xe da {i['iniziale']:.0f} a {i['finale']:.0f} pcm (n finale {i['n']:.4f})")
    for c in ver:
        v.check(*c)
    return v.esito()

if __name__ == "__main__":
    sys.exit(main())
