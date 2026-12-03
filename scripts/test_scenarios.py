#!/usr/bin/env python3
"""Valida gli scenari della nave completa (Plant.Examples). Ogni scenario parte dopo 1500 s di assestamento.

- VariazioneCarico: avanti tutta -> metà potenza (rampa di 300 s) -> avanti tutta. Frequenza sempre entro
  ±1.5 Hz; T media, pressione del primario e livelli dei GV tornano ai riferimenti; niente scram;
  la velocità finale torna quella iniziale.
- CrashStop: da +150 a -105 giri/min in 30 s. La nave si ferma e va indietro; niente scram; frequenza entro
  58-66 Hz (il rigetto del carico di propulsione dà una sovravelocità transitoria sotto lo scatto al 110 %);
  pressione del vapore sotto 7.5 MPa.
- MareMosso (rollio ±15°, beccheggio ±5°, sussulto ±1 m/s2): regime stabile, oscillazioni limitate di potenza,
  frequenza e livelli; niente scram.
- Scram: potenza del reattore al calore di decadimento (entro 20 % della curva ANS dopo 10 minuti), turbine
  scattate senza sovravelocità (< +10 %), bypass che limita la pressione del vapore (< 7 MPa), diesel che regge il
  quadro (frequenza minima > 57 Hz, finale entro 58.5-60.5 Hz: statismo del diesel), primario senza ebollizione, pressione del primario
  sopra la soglia di scram per bassa pressione (13.5 MPa), nave che rallenta.
- PerditaPompa (pompa dell'anello 2): scram per bassa portata (causa 3) entro 10 s, poi la stessa catena di emergenza.
- ScattoTurbina (TG 1): niente scram; il TG 2 regge al più circa 31 MW (2 x 50 %); la propulsione si riduce e la nave
  scende a circa metà potenza; il bypass del GV 1 tiene la pressione sotto 7 MPa.
- Blackout (scatto di entrambi i TG, senza scram): emergenza per bassa frequenza, diesel sul quadro, reattore in potenza
  ridotta con il vapore sui bypass; niente scram; attesa a caldo con la fissione attiva (riferimento a vuoto 280 °C).

Con --nave portacontainer gli stessi controlli sugli scenari della portacontainer (Plant.Examples.ContainerShip, un
asse con 2 motori in tandem), con le soglie di velocità della nave (sim.NAVI) e in più il regime (SteadyState); il crash stop
della portacontainer inverte in 120 s (R-CS-3), nel blackout l'esito della logica di emergenza si riporta (R-CS-4).

Uso: python3 scripts/test_scenarios.py [--nave portacontainer|militare]   (portacontainer di default)
"""
import sys

import numpy as np

from sim import Verifiche, nave_da_argv, run_model
from test_neutronics import E_ANS as E, L_ANS as L

NOME_NAVE, NAVE, _ = nave_da_argv(sys.argv[1:])
PKG = NAVE["pkg"]
T_SAT_PRIM = 617.9  # K a 15.5 MPa
H_MARE = 104.9e3  # J/kg, acqua a 25 °C (temperatura del mare): limite inferiore fisico dell'alimento (C-06)


def carica(nome):
    df = run_model(f"{PKG}.{nome}")
    df.columns = [c.replace("impianto.", "") for c in df.columns]
    return df, df["time"].to_numpy()


def valore(df, t, nome, tt):
    return df[nome].to_numpy()[min(np.searchsorted(t, tt), len(t) - 1)]


def main() -> int:
    v = Verifiche()
    print(f"Nave: {NOME_NAVE} ({PKG})")

    if NOME_NAVE != "militare":
        # il regime della nave militare è in test_loop_pwr_ship.py
        print("SteadyState")
        df, t = carica("SteadyState")
        f = df.iloc[-1]
        print(f"      reattore {f['P_termica'] / 1e6:.1f} MW, {f['v_nodi']:.3f} nodi, frequenza {f['f']:.3f} Hz, "
              f"TG {f['P_elettrica'] / 1e6:.2f} MW, propulsione {f['P_propulsione'] / 1e6:.2f} MW")
        v.check("niente scram", float(df["primario.nocciolo.protezioni.t_trip"].iloc[-1] > 0), 0)
        v.check("velocità di progetto [nodi]", f["v_nodi"] - NAVE["v_nom"], 0.05)
        v.check("reattore sotto i 180 MW nominali", float(f["P_termica"] > 180e6), 0)
        v.check("frequenza a 60 Hz [Hz]", f["f"] - 60, 0.01)
        v.check("T media al riferimento [K]", f["T_media.y"] - 568.15, 0.5)

    print("LoadChange")
    df, t = carica("LoadChange")
    s = t > 1500
    f = df["f"].to_numpy()[s]
    print(f"      frequenza {f.min():.2f}..{f.max():.2f} Hz; reattore a metà potenza "
          f"{valore(df, t, 'P_termica', NAVE['t_meta']) / 1e6:.1f} MW; finale {df['P_termica'].iloc[-1] / 1e6:.1f} MW, "
          f"{df['v_nodi'].iloc[-1]:.2f} nodi")
    v.check("frequenza entro ±1.5 Hz [Hz]", np.max(np.abs(f - 60)), 1.5)
    v.check("niente scram", float(df["primario.nocciolo.protezioni.t_trip"].iloc[-1] > 0), 0)
    v.check("T media torna al riferimento [K]", df["T_media.y"].iloc[-1] - 568.15, 0.5)
    v.check("pressione del primario al riferimento [MPa]", (df["primario.p_prz"].iloc[-1] - 15.5e6) / 1e6, 0.05)
    for k in (1, 2):
        v.check(f"livello del GV {k} torna al riferimento [m]", df[f"gv[{k}].livello"].iloc[-1] - 1.5, 0.1)
    v.check("velocità finale = iniziale [nodi]", df["v_nodi"].iloc[-1] - valore(df, t, "v_nodi", 1499), 0.1)

    print("CrashStop")
    df, t = carica("CrashStop")
    s = t > 1500
    vn = df["v_nodi"].to_numpy()
    i = np.argmax(s & (vn <= 0))
    print(f"      nave ferma a {t[i] - 1500:.0f} s dal comando; finale {vn[-1]:.1f} nodi; frequenza "
          f"{df['f'].to_numpy()[s].min():.2f}..{df['f'].to_numpy()[s].max():.2f} Hz; vapore max "
          f"{df['gv[1].p_vapore'].max() / 1e6:.2f} MPa")
    v.check("la nave si ferma e va indietro", float(vn[-1] >= -5), 0)
    v.check("niente scram", float(df["primario.nocciolo.protezioni.t_trip"].iloc[-1] > 0), 0)
    # rigetto di quasi tutto il carico (propulsione da 48 MW a zero in circa 10 s): sovravelocità transitoria sotto lo
    # scatto per sovravelocità (110 %, 66 Hz)
    v.check("frequenza entro 58-66 Hz", float(not (58 < df["f"].to_numpy()[s].min() and df["f"].to_numpy()[s].max() < 66)), 0)
    v.check("pressione del vapore sotto 7.5 MPa", float(df["gv[1].p_vapore"].max() >= 7.5e6), 0)

    print("HeavySea")
    df, t = carica("HeavySea")
    s = t > 1500
    P = df["P_termica"].to_numpy()[s]
    print(f"      potenza {P.min() / 1e6:.1f}..{P.max() / 1e6:.1f} MW, frequenza "
          f"{df['f'].to_numpy()[s].min():.2f}..{df['f'].to_numpy()[s].max():.2f} Hz, livello GV "
          f"{df['gv[1].livello'].to_numpy()[s].min():.2f}..{df['gv[1].livello'].to_numpy()[s].max():.2f} m")
    v.check("niente scram", float(df["primario.nocciolo.protezioni.t_trip"].iloc[-1] > 0), 0)
    v.check("potenza entro ±5 % della media", np.max(np.abs(P / P.mean() - 1)), 0.05)
    v.check("frequenza entro ±0.5 Hz [Hz]", np.max(np.abs(df["f"].to_numpy()[s] - 60)), 0.5)
    v.check("livello GV entro ±0.3 m [m]", np.max(np.abs(df["gv[1].livello"].to_numpy()[s] - 1.5)), 0.3)

    print("Scram (a 1500 s)")
    df, t = carica("Scram")
    s = t > 1500
    q = valore(df, t, "primario.nocciolo.decadimento.q", 2100)
    q_rif = np.sum(E * np.exp(-L * 600))
    print(f"      a 600 s dallo scram: {100 * q:.2f} % (ANS, spegnimento istantaneo: {100 * q_rif:.2f} %); "
          f"frequenza minima {df['f'].to_numpy()[s].min():.2f} Hz, finale {df['f'].iloc[-1]:.2f} Hz; "
          f"vapore max {df['gv[1].p_vapore'].max() / 1e6:.2f} MPa; TG max {df['rotore[1].w'].max() / 376.99 * 100 - 100:+.1f} %")
    v.check("calore di decadimento vs ANS a 600 s [rel]", q / q_rif - 1, 0.2)
    v.check("TG senza sovravelocità (< +10 %)", float(df["rotore[1].w"].max() >= 1.1 * 376.99), 0)
    v.check("bypass: pressione del vapore sotto 7 MPa", float(df["gv[1].p_vapore"].max() >= 7e6), 0)
    v.check("diesel: frequenza minima sopra 57 Hz", float(df["f"].to_numpy()[s].min() <= 57), 0)
    v.check("diesel: frequenza finale 58.5-60.5 Hz", float(not 58.5 < df["f"].iloc[-1] < 60.5), 0)
    v.check("niente ebollizione nel nocciolo", float(df["primario.nocciolo.T_uscita"].max() >= T_SAT_PRIM), 0)
    v.check("pressione del primario sopra 13.5 MPa", float(df["primario.p_prz"].to_numpy()[s].min() <= 13.5e6), 0)
    v.check(f"la nave rallenta (< {NAVE['v_scram']:g} nodi a fine prova)", float(df["v_nodi"].iloc[-1] >= NAVE["v_scram"]), 0)

    print("PerditaPompa (anello 2, a 1500 s)")
    df, t = carica("PumpLoss")
    s = t > 1500
    t_trip = df["primario.nocciolo.protezioni.t_trip"].iloc[-1]
    print(f"      scram a {t_trip:.1f} s (causa {int(df['primario.nocciolo.protezioni.causa'].iloc[-1])}); frequenza minima "
          f"{df['f'].to_numpy()[s].min():.2f} Hz; vapore max {df['gv[1].p_vapore'].max() / 1e6:.2f} MPa; "
          f"p primario min {df['primario.p_prz'].to_numpy()[s].min() / 1e6:.2f} MPa")
    v.check("scram per bassa portata (causa 3)", df["primario.nocciolo.protezioni.causa"].iloc[-1] - 3, 0)
    v.check("scram entro 10 s [s]", t_trip - 1500, 10)
    v.check("pressione del vapore sotto 7 MPa", float(df["gv[1].p_vapore"].max() >= 7e6), 0)
    v.check("niente ebollizione nel nocciolo", float(df["primario.nocciolo.T_uscita"].max() >= T_SAT_PRIM), 0)
    v.check("frequenza minima sopra 57 Hz", float(df["f"].to_numpy()[s].min() <= 57), 0)

    print("ScattoTurbina (TG 1, a 1500 s)")
    df, t = carica("TurbineTrip")
    s = t > 1500
    print(f"      TG 2 fino a {df['gen[2].P_elettrica'].max() / 1e6:.1f} MW; frequenza {df['f'].to_numpy()[s].min():.2f}.."
          f"{df['f'].to_numpy()[s].max():.2f} Hz; velocità finale {df['v_nodi'].iloc[-1]:.1f} nodi; "
          f"vapore GV 1 max {df['gv[1].p_vapore'].max() / 1e6:.2f} MPa; reattore finale {df['P_termica'].iloc[-1] / 1e6:.0f} MW")
    v.check("niente scram", float(df["primario.nocciolo.protezioni.t_trip"].iloc[-1] > 0), 0)
    v.check("TG 2 non oltre 31 MW (2 x 50 %)", float(df["gen[2].P_elettrica"].max() > 31e6), 0)
    v.check("frequenza minima sopra 58 Hz", float(df["f"].to_numpy()[s].min() <= 58), 0)
    a, b = NAVE["v_meta"]
    v.check(f"nave a circa metà potenza ({a:g}-{b:g} nodi)", float(not a < df["v_nodi"].iloc[-1] < b), 0)
    v.check("bypass del GV 1: pressione sotto 7 MPa", float(df["gv[1].p_vapore"].max() >= 7e6), 0)

    print("Blackout (TG 1 e 2, a 1500 s)")
    df, t = carica("Blackout")
    s = t > 1500
    print(f"      frequenza minima {df['f'].to_numpy()[s].min():.2f} Hz, finale {df['f'].iloc[-1]:.2f} Hz; reattore finale "
          f"{df['P_termica'].iloc[-1] / 1e6:.0f} MW; vapore max {df['gv[1].p_vapore'].max() / 1e6:.2f} MPa")
    v.check("niente scram", float(df["primario.nocciolo.protezioni.t_trip"].iloc[-1] > 0), 0)
    if NAVE["emergenza_blackout"]:
        v.check("emergenza attivata", float(df["logica.emergenza"].iloc[-1] < 0.5), 0)
    else:
        # il diesel regge hotel e ausiliari (frequenza minima e finale verificate sotto); la frequenza minima sta sulla
        # soglia dell'emergenza (58 Hz): l'esito della logica si riporta, non si verifica (R-CS-4)
        print(f"      emergenza {'attivata' if df['logica.emergenza'].iloc[-1] > 0.5 else 'non attivata'}")
        v.check("propulsione nulla a fine prova [MW]", df["P_propulsione"].iloc[-1] / 1e6, 0.01)
    v.check("frequenza minima sopra 57 Hz", float(df["f"].to_numpy()[s].min() <= 57), 0)
    v.check("diesel: frequenza finale 58.5-60.5 Hz", float(not 58.5 < df["f"].iloc[-1] < 60.5), 0)
    v.check("reattore sotto il 60 % (vapore solo ai bypass)", float(df["P_termica"].iloc[-1] >= 0.6 * 180e6), 0)
    # riferimento a vuoto (280 °C) sopra la saturazione all'apertura del bypass: attesa a caldo, barre non a fine corsa
    v.check("attesa a caldo: fissione attiva a fine prova (n > 1 %)", float(df["primario.nocciolo.n"].iloc[-1] <= 0.01), 0)
    v.check("pressione del vapore sotto 7 MPa", float(df["gv[1].p_vapore"].max() >= 7e6), 0)
    # C-06: con m_flow_small troppo grande nei tubi del preriscaldatore l'alimento arrivava al GV sotto la T del mare
    h_f = min(df[f"gv[{k}].secondario.h_f"].to_numpy()[s].min() for k in (1, 2))
    print(f"      alimento ai GV: entalpia minima {h_f / 1e3:.1f} kJ/kg")
    v.check("alimento ai GV sopra la temperatura del mare", float(h_f <= H_MARE), 0)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
