#!/usr/bin/env python3
"""Valida il blocco dell'estrazione delle barre su alto start-up rate (Controls.RodWithdrawalBlock, A-CTL-18).

Banco Controls.Examples.TestRodWithdrawalBlock: cinetica puntiforme a 6 gruppi senza retroazioni, critica allo 0.1 %
con le barre al 30 %; a 10 s il regolatore chiede l'estrazione completa.
- canale dello start-up rate: sur_misurato è il ritardo del primo ordine (T_filtro = 2 s) del SUR istantaneo
  60/ln10 (dn/dt)/n, ricalcolato qui integrando esattamente l'equazione del filtro con il SUR lineare tra i campioni d'uscita (0.05 s:
  errore dovuto ai salti del SUR agli eventi del blocco);
- logica: nella fascia 1e-6 < n < 0.15 il blocco è attivo sopra 1.5 decadi/min del SUR misurato e si rilascia sotto 1.0;
  mentre è attivo le barre non salgono; sopra il 15 % è escluso (REF-105) e le barre riprendono a salire;
- niente chattering (R-CS-6): con il filtro poche commutazioni; senza filtro (T_filtro = 1e-4 s) il SUR istantaneo,
  che contiene la risposta pronta al moto delle barre, fa commutare il blocco ogni pochi millisecondi.

Uso: python3 scripts/test_rod_withdrawal_block.py
"""
import os
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCore.Controls.Examples.TestRodWithdrawalBlock"
T_FILTRO, SUR_MAX, SUR_RIL, N_MIN, N_MAX = 2.0, 1.5, 1.0, 1e-6, 0.15


def filtro(t, u, tau, y0=0.0):
    """Ritardo del primo ordine tau dy/dt = u - y con u lineare a tratti tra i campioni (soluzione esatta)."""
    y = np.empty_like(u)
    y[0] = y0
    for k in range(1, len(t)):
        h = t[k] - t[k - 1]
        if h <= 0:  # riga duplicata all'evento
            y[k] = y[k - 1]
            continue
        a = np.exp(-h / tau)
        s = (u[k] - u[k - 1]) / h
        # u(t) = u[k-1] + s (t - t[k-1]): y = u - s tau + (y0 - u0 + s tau) e^{-h/tau}
        y[k] = u[k] - s * tau + (y[k - 1] - u[k - 1] + s * tau) * a
    return y


def commutazioni(b):
    return int(np.sum(np.diff(b.astype(int)) != 0))


def main() -> int:
    v = Verifiche()
    # niente riuso (SIM_RIUSA=1): la seconda simulazione qui sotto rilancia lo stesso modello a 30 s e lascia in build/
    # un CSV e un .mos con stopTime, che il riuso rifiuterebbe sempre; il banco dura pochi secondi, si rilancia
    os.environ.pop("SIM_RIUSA", None)
    df = run_model(MOD)
    t = df["time"].to_numpy()
    n, z = df["cinetica.n"].to_numpy(), df["barre.z"].to_numpy()
    sur, surm = df["bloccoEstrazione.sur"].to_numpy(), df["bloccoEstrazione.sur_misurato"].to_numpy()
    b = df["bloccoEstrazione.blocco"].to_numpy() > 0.5
    fascia = (n > N_MIN) & (n < N_MAX)

    print("Canale dello start-up rate (T_filtro = 2 s)")
    rif = filtro(t, sur, T_FILTRO)
    v.check("SUR misurato = ritardo del primo ordine del SUR istantaneo [decadi/min]", np.max(np.abs(surm - rif)), 2e-2)
    print(f"      SUR istantaneo massimo prima del primo blocco {sur[:np.argmax(b)].max():.2f} decadi/min "
          f"(misurato {surm[:np.argmax(b)].max():.2f}): il canale interviene con il suo ritardo")

    print("Logica del blocco")
    v.check("attivo sopra 1.5 decadi/min nella fascia (campioni contrari)",
            np.sum(fascia & (surm > SUR_MAX + 1e-6) & ~b), 0)
    v.check("rilasciato sotto 1.0 decadi/min (campioni contrari)", np.sum(b & (surm < SUR_RIL - 1e-6)), 0)
    salita = np.diff(z)
    v.check("barre ferme o in inserimento mentre il blocco è attivo [-]", max(0.0, salita[b[:-1]].max()), 1e-9)
    tenuta = (t > 60) & (t < 115)
    print(f"      tra 60 e 115 s: barre a z = {z[tenuta].min():.4f}…{z[tenuta].max():.4f}, SUR misurato "
          f"{surm[tenuta].min():.3f}…{surm[tenuta].max():.3f} decadi/min, potenza {n[tenuta][0]:.2e} → {n[tenuta][-1]:.2e}")
    v.check("con le barre trattenute il SUR resta nella fascia di isteresi",
            float(not (SUR_RIL <= surm[tenuta].min() and surm[tenuta].max() <= SUR_MAX)), 0)
    sopra = n > N_MAX * (1 + 1e-6)  # la riga dell'evento a n = 0.15 ha ancora il valore prima della commutazione
    v.check("sopra il 15 % il blocco è escluso (campioni bloccati)", np.sum(b & sopra), 0)
    v.check("sopra il 15 % le barre riprendono a salire", float(z[-1] <= z[tenuta].max()), 0)

    print("Chattering (R-CS-6)")
    c = commutazioni(b)
    print(f"      con il filtro: {c} commutazioni in {t[-1]:.0f} s, blocco attivo per {np.sum(np.diff(t)[b[:-1]]):.0f} s")
    v.check("con il filtro: al massimo 20 commutazioni", float(c > 20), 0)
    os.environ["SIM_FLAGS"] = "-override=bloccoEstrazione.T_filtro=1e-4"
    try:
        dg = run_model(MOD, 30)
    finally:
        del os.environ["SIM_FLAGS"]
    cg = commutazioni(dg["bloccoEstrazione.blocco"].to_numpy() > 0.5)
    print(f"      senza filtro (T_filtro = 1e-4 s): {cg} commutazioni in 30 s; barre a z = {dg['barre.z'].iloc[-1]:.4f} "
          f"(con il filtro {z[np.searchsorted(t, 30)]:.4f})")
    v.check("senza filtro il blocco oscilla (oltre 1000 commutazioni in 30 s)", float(cg <= 1000), 0)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
