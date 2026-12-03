#!/usr/bin/env python3
"""Valida Combustibile, Retroazioni, BarreControllo e LogicaScram contro soluzioni in forma chiusa.

- Combustibile: gradino di potenza con refrigerante fisso -> primo ordine con tau = C/UA, per ogni nodo.
- Retroazioni: rho = aD (Tf - Tf_rif) + aM (Tm - Tm_rif).
- Barre: rampa a v_max, avvicinamento esponenziale nella banda, scram con ritardo e velocità v_scram,
  curva integrale a S.
- LogicaScram: istante e causa del trip di sovrapotenza su una rampa di potenza.

Uso: python3 scripts/test_fuel_rods.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

PKG = "SeaCore.Reactor.Examples"


def main() -> int:
    v = Verifiche()

    # --- Combustibile + retroazioni
    print("TestFuel")
    P_nom, dT_nom, tau = 180e6, 350.0, 5.0
    UA = P_nom / dT_nom
    T_refr = 568.15
    df = run_model(f"{PKG}.TestFuel")
    t = df["time"].to_numpy()

    def T_nodo(tt, n_nodi, f):
        P = np.where(tt < 1, 0.5 * P_nom, 0.5 * P_nom + 0.5 * P_nom * (1 - np.exp(-(tt - 1) / tau)))
        return T_refr + n_nodi * f * P / UA

    sel = np.abs(t - 1) > 1e-3
    err = np.max(np.abs(df["c1.T[1]"].to_numpy()[sel] - T_nodo(t[sel], 1, 1.0)))
    v.check("c1: T(t) primo ordine, tau = C/UA [K]", err, 1e-4)
    for i, f in enumerate((0.25, 0.5, 0.25), start=1):
        err = np.max(np.abs(df[f"c3.T[{i}]"].to_numpy()[sel] - T_nodo(t[sel], 3, f)))
        v.check(f"c3 nodo {i} (forma {f}) [K]", err, 1e-4)
    # media pesata con la forma: Tc + n*sum(f^2)*P/UA (più alta della media semplice se la forma è piccata)
    f = np.array([0.25, 0.5, 0.25])
    Tm3 = T_refr + 3 * np.sum(f**2) * (T_nodo(t[sel], 1, 1.0) - T_refr)
    v.check("c3: T_media pesata = Tc + 3 sum(f^2) P/UA [K]", np.max(np.abs(df["c3.T_media"].to_numpy()[sel] - Tm3)), 1e-4)
    rho_rif = -2.5e-5 * (df["c1.T_media"] - (568.15 + 350)) - 2.0e-4 * 10
    v.check("retroazioni: rho = aD dTf + aM dTm", np.max(np.abs(df["fb.rho"] - rho_rif)), 1e-12)
    print(f"      T combustibile a regime: {df['c1.T[1]'].iloc[-1] - 273.15:.1f} °C, "
          f"rho retroazione finale {df['fb.rho'].iloc[-1] * 1e5:.0f} pcm")

    # --- Barre e scram
    print("TestDoppler")
    df = run_model(f"{PKG}.TestDoppler")
    aD, Tr = -2.5e-5, 568.15 + 350
    Tf = df["Tf.y"].to_numpy()
    rl, rr = df["lineare.rho_D"].to_numpy(), df["radice.rho_D"].to_numpy()
    v.check("Doppler in sqrt(T): 2 aD sqrt(Tr)(sqrt(Tf) - sqrt(Tr))", np.max(np.abs(rr - 2 * aD * np.sqrt(Tr) * (np.sqrt(Tf) - np.sqrt(Tr)))), 1e-12)
    vicino = np.abs(Tf - Tr) <= 20
    # sviluppo al secondo ordine: rr - rl = -aD (Tf - Tr)^2/(4 Tr) + O(dT^3)
    v.check("|dT| <= 20 K: sqrt(T) - lineare = -aD dT^2/(4 Tr) [pcm]",
            np.max(np.abs(rr - rl + aD * (Tf - Tr) ** 2 / (4 * Tr))[vicino]) * 1e5, 0.01)
    v.check("sqrt(T) meno negativo del lineare lontano da Tf_rif (concavità)", float(np.any(rr < rl - 1e-15)), 0)
    Tu, iu = np.unique(Tf, return_index=True)
    k = np.gradient(rr[iu], Tu)
    v.check("coefficiente locale = aD sqrt(Tr/Tf) [rel]", np.max(np.abs(k[5:-5] / (aD * np.sqrt(Tr / Tu[5:-5])) - 1)), 1e-3)
    print(f"      a 1768 K: lineare {rl[-1] * 1e5:.0f} pcm, sqrt(T) {rr[-1] * 1e5:.0f} pcm; coefficiente locale "
          f"{k[-2] * 1e5:.2f} pcm/K (a Tf_rif {aD * 1e5:.2f})")

    print("TestRodsScram")
    v_max, v_scram, rit, banda, W = 1 / 300, 1 / 2.5, 0.2, 0.005, 0.08
    df = run_model(f"{PKG}.TestRodsScram")
    t = df["time"].to_numpy()
    t_banda = 10 + (0.3 - banda) / v_max  # ingresso nella banda proporzionale
    z_rif = np.where(t < 10, 0.5,
            np.where(t < t_banda, 0.5 + (t - 10) * v_max,
                     0.8 - banda * np.exp(-(t - t_banda) * v_max / banda)))
    sel = t < 199.99
    v.check("barre1: z(t) posizionatore [-]", np.max(np.abs(df["barre1.z"].to_numpy()[sel] - z_rif[sel])), 1e-6)
    z_prima = z_rif[np.searchsorted(t, 200.2) - 1]
    t_zero = 200.2 + z_prima / v_scram
    v.check("barre1: scram manuale a 200 s (t_trip) [s]", df["logica1.t_trip"].iloc[-1] - 200, 1e-6)
    v.check("barre1: causa = 4 (manuale)", df["logica1.causa"].iloc[-1] - 4, 0)
    sel = (t > 200.21) & (t < t_zero - 0.01)
    z_caduta = z_prima - (t[sel] - 200.2) * v_scram
    v.check("barre1: caduta a v_scram dopo il ritardo [-]", np.max(np.abs(df["barre1.z"].to_numpy()[sel] - z_caduta)), 1e-5)
    v.check("barre1: barre inserite a fine prova", df["barre1.z"].iloc[-1], 1e-9)
    z = df["barre1.z"].to_numpy()
    v.check("curva integrale a S: rho(z) [-]",
            np.max(np.abs(df["barre1.rho"] - W * (z - np.sin(2 * np.pi * z) / (2 * np.pi)))), 1e-12)
    # trip di sovrapotenza: n = 1 + 0.3 t/30 supera 1.18 a t = 18 s
    v.check("logica2: trip sovrapotenza a 18 s [s]", df["logica2.t_trip"].iloc[-1] - 18, 1e-6)
    v.check("logica2: causa = 1 (potenza)", df["logica2.causa"].iloc[-1] - 1, 0)
    i = np.argmin(np.abs(t - (18.2 + 0.5 / v_scram + 0.05)))
    v.check("barre2: inserite 0.2 + 1.25 s dopo il trip", df["barre2.z"][i], 1e-9)
    v.check("logica2: scram memorizzato anche quando n scende",
            float(df["logica2.scram"].iloc[-1] < 0.5), 0)

    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
