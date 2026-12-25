#!/usr/bin/env python3
"""Valida le regolazioni dell'iPWR senza livello (Controls.Examples.ControlsIPWR).

Impianto: primario integrale con i 2 moduli GV once-through e le valvole delle turbine. Regolazioni: alimento =
richiesta di carico + PI sulla pressione del vapore (RegolatoreAlimentoOT), barre sulla T media costante a 295 °C
(RegolatoreTmedia) alzata dal limitatore del surriscaldamento sotto 15 K (RegolatoreSurriscaldamento), pressurizzatore
(RegolatorePressione), protezioni con il basso surriscaldamento al posto del basso livello (ProtezioniIPWR).
Carico delle turbine -10 % a 300 s e ritorno al 100 % a 1500 s.

- Regime iniziale (prima del gradino): pressione del vapore al riferimento, surriscaldamento vicino a 25 K.
- Dopo ciascun gradino (medie sugli ultimi 100 s del tratto): pressione del vapore di nuovo al riferimento (azione
  integrale); alimento = vapore = richiesta (bilancio di massa del GV once-through); potenza del reattore + pompe =
  potenza ai GV = potenza del vapore (bilancio di energia); potenza proporzionale al carico (entro il 2 %);
  surriscaldamento sopra la soglia del limitatore (15 K) e sotto il limite fisico (ramo caldo 310 °C meno la saturazione
  a 5.5 MPa, 270 °C: 40 K): con la T media costante il surriscaldamento cresce a carico parziale (A-CTL-01, A-CTL-09);
  T media = riferimento corretto.
- Segni subito dopo la riduzione di carico: pressione del vapore in salita, alimento in calo, potenza del reattore
  in calo (retroazione e barre); nessuno scram; pressurizzatore entro ±0.3 MPa.

Uso: python3 scripts/test_controls_ipwr.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

MOD = "SeaCore.Controls.Examples.ControlsIPWR"
P_RIF, S_RIF, S_LIM, S_MAX, M_NOM = 5.5e6, 25.0, 15.0, 40.0, 39.6


def media(df, col, t0, t1):
    t = df["time"].to_numpy()
    return df[col].to_numpy()[(t >= t0) & (t <= t1)].mean()


def controlli(df, check, s_rif=S_RIF, alimento="alimento[1].m_flow_in"):
    """Controlli del banco ControlsIPWR (anche il duale di SeaCoreTP: s_rif=None salta il surriscaldamento di SeaCore,
    alimento = colonna della portata di alimento)."""
    t = df["time"].to_numpy()

    print("Regime iniziale (200-300 s)")
    check("pressione del vapore = riferimento [MPa]", (media(df, "gv[1].p_vapore", 200, 300) - P_RIF) / 1e6, 0.01)
    if s_rif is not None:
        check("surriscaldamento circa 25 K [K]", media(df, "gv[1].surriscaldamento", 200, 300) - s_rif, 2)

    for nome, t0, t1, carico in (("carico 90 % (1400-1500 s)", 1400, 1500, 0.9),
                                 ("carico 100 % (2600-2700 s)", 2600, 2700, 1.0)):
        print(nome)
        p = media(df, "gv[1].p_vapore", t0, t1)
        m_a = media(df, alimento, t0, t1)
        m_v = media(df, "m_vapore[1]", t0, t1)
        P = media(df, "primario.P_termica", t0, t1) + media(df, "primario.W_pompe", t0, t1)
        Qgv = media(df, "primario.Q_gv[1]", t0, t1) + media(df, "primario.Q_gv[2]", t0, t1)
        Qv = media(df, "Q_vapore[1]", t0, t1) + media(df, "Q_vapore[2]", t0, t1)
        s = media(df, "gv[1].surriscaldamento", t0, t1)
        Tm = media(df, "T_media.y", t0, t1)
        Tr = media(df, "regBarre.T_rif_attuale", t0, t1)
        check("pressione del vapore = riferimento [MPa]", (p - P_RIF) / 1e6, 0.01)
        check("alimento = vapore [rel]", m_a / m_v - 1, 2e-3)
        # richiesta = carico x portata nominale: a carico parziale il vapore è più surriscaldato e le valvole fanno passare
        # una portata un po' diversa; il PI sulla pressione (±5 %) compensa (-1.7 % al 90 %)
        check("alimento = richiesta [rel]", m_a / (carico * M_NOM) - 1, 0.03)
        check("P_reattore + P_pompe = Q_GV [rel]", P / Qgv - 1, 2e-3)
        check("Q_GV = potenza del vapore [rel]", Qgv / Qv - 1, 2e-3)
        check("potenza proporzionale al carico [rel]", media(df, "primario.P_termica", t0, t1) / (carico * 180.9e6) - 1, 0.02)
        check("surriscaldamento sopra la soglia del limitatore", float(s <= S_LIM), 0)
        check("surriscaldamento sotto il limite fisico", float(s >= S_MAX), 0)
        check("T media = riferimento corretto [K]", Tm - Tr, 0.3)
        print(f"      p {p / 1e6:.4f} MPa, alimento {m_a:.2f} kg/s, reattore {media(df, 'primario.P_termica', t0, t1) / 1e6:.1f} MW, "
              f"surriscaldamento {s:.1f} K, T media {Tm - 273.15:.2f} °C (riferimento {Tr - 273.15:.2f}, "
              f"correzione {media(df, 'regSurriscaldamento.dT_rif', t0, t1):+.2f} K)")

    print("Segni e limiti")
    a = (t > 300) & (t < 310)
    check("carico -10 %: pressione del vapore in salita", float(df["gv[1].p_vapore"][a].max() <= P_RIF + 1e4), 0)
    check("carico -10 %: alimento in calo", float(df[alimento][a].min() >= 0.95 * M_NOM), 0)
    b = (t > 300) & (t < 400)
    check("carico -10 %: potenza del reattore in calo", float(df["primario.P_termica"][b].min() >= 175e6), 0)
    check("nessuno scram", df["protezioni.causa"].max(), 0)
    check("pressurizzatore entro ±0.3 MPa [MPa]", np.max(np.abs(df["primario.p_prz"] - 15.5e6)) / 1e6, 0.3)
    print(f"      estremi: p vapore {df['gv[1].p_vapore'].min() / 1e6:.3f}..{df['gv[1].p_vapore'].max() / 1e6:.3f} MPa, "
          f"surriscaldamento {df['gv[1].surriscaldamento'].min():.1f}..{df['gv[1].surriscaldamento'].max():.1f} K, "
          f"reattore {df['primario.P_termica'].min() / 1e6:.1f}..{df['primario.P_termica'].max() / 1e6:.1f} MW, "
          f"pressurizzatore {df['primario.p_prz'].min() / 1e6:.3f}..{df['primario.p_prz'].max() / 1e6:.3f} MPa")


def main() -> int:
    v = Verifiche()
    controlli(run_model(MOD), v.check)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
