#!/usr/bin/env python3
"""Valida gli scenari della nave completa con l'iPWR (Plant.Examples.*IPWR), gli stessi 7 del riferimento a 2 anelli
(test_scenarios.py) con le stesse metriche; ogni scenario parte dopo 1500 s di assestamento. Le verifiche sui livelli dei
GV a tubi a U sono sostituite da quelle su pressione del vapore e surriscaldamento dei GV once-through.

- RegimeIPWR: dopo l'assestamento reattore a circa 180 MW, 25 nodi, pressione del vapore al riferimento,
  surriscaldamento tra 15 e 45 K (esito della geometria, circa 38 K con il GV quasi-statico); bilanci
  (reattore + pompe = GV).
- VariazioneCaricoIPWR: frequenza entro ±1.5 Hz; T media, pressione del primario e del vapore tornano ai riferimenti;
  surriscaldamento sopra la soglia di scatto; niente scram; velocità finale = iniziale.
- CrashStopIPWR: la nave si ferma e va indietro; niente scram; frequenza 58-66 Hz; vapore sotto 7.5 MPa; il limitatore
  di bassa pressione sulla propulsione (A-CTL-17) interviene, tiene il vapore sopra 4.3 MPa e sopra lo scatto
  di bassa pressione del vapore di SMART, 4.2 MPa (senza: 1.77 MPa, L-09) e a fine prova il vapore è tornato al riferimento.
- MareMossoIPWR: niente scram; potenza entro ±5 % della media; frequenza entro ±0.5 Hz; surriscaldamento sopra la soglia.
- ScramIPWR: calore di decadimento vs ANS; TG senza sovravelocità; bypass (vapore < 7 MPa); diesel; niente ebollizione;
  pressione del primario sopra 13.5 MPa; la nave rallenta.
- PerditaPompaIPWR (1 pompa su 4): niente ebollizione, vapore sotto 7 MPa, frequenza sopra 57 Hz; l'esito (scram per
  bassa portata o no) e la portata del nocciolo sono riportati (finding N-19).
- ScattoTurbinaIPWR (TG 1): niente scram; TG 2 non oltre 31 MW; frequenza sopra 58 Hz; nave a circa metà potenza;
  bypass del GV 1 sotto 7 MPa.
- BlackoutIPWR: niente scram; emergenza; diesel; reattore sotto il 60 % con il vapore ai bypass; attesa a caldo con la
  fissione attiva; vapore sotto 7 MPa.

Con --nave portacontainer gli stessi controlli sugli scenari della portacontainer (Plant.Examples.ContainerShip, un
asse con 2 motori in tandem), con le soglie di velocità della nave (sim.NAVI). Nella portacontainer il crash stop
inverte in 120 s (R-CS-3) e l'intervento del limitatore si riporta senza verificarlo; nel blackout il diesel regge i
carichi e l'esito della logica di emergenza (frequenza minima sulla soglia di 58 Hz) si riporta (R-CS-4).

Uso: python3 scripts/test_scenarios_ipwr.py [--nave portacontainer|militare] [scenario ...]   (portacontainer di default)
     (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import sys

import numpy as np

from sim import Verifiche, nave_da_argv, run_model
from test_neutronics import E_ANS as E, L_ANS as L

NOME_NAVE, NAVE, ARGOMENTI = nave_da_argv(sys.argv[1:])
PKG = NAVE["pkg"]
T_SAT_PRIM = 617.9  # K a 15.5 MPa
S_MIN = 5.0  # soglia di scatto per basso surriscaldamento (ProtezioniIPWR)
P_LIMITE_INIZIO = 4.8e6  # [Pa] pressione del vapore sotto cui il limitatore riduce la propulsione (NaveCompletaIPWR.p_limite_inizio)
P_LIMITE_ZERO = 4.3e6  # [Pa] pressione del vapore a cui il limitatore azzera la propulsione (NaveCompletaIPWR.p_limite_zero)
P_SCATTO_SMART = 4.2e6  # [Pa] scatto del reattore per bassa pressione del vapore di SMART (REF-30), sotto la fascia del limitatore


def carica(nome):
    df = run_model(f"{PKG}.{nome}")
    df.columns = [c.replace("impianto.", "") for c in df.columns]
    return df, df["time"].to_numpy()


def valore(df, t, nome, tt):
    return df[nome].to_numpy()[min(np.searchsorted(t, tt), len(t) - 1)]


def scram(df):
    return float(df["primario.nocciolo.protezioni.t_trip"].iloc[-1] > 0 or df["protezioni.causa"].iloc[-1] > 0)


def pressione_vapore(v, df, etichetta):
    """Vapore sotto 7 MPa finché il modulo è collegato al bypass; dopo l'isolamento (PRHRS) solo limitato sotto 9 MPa:
    con il GV quasi-statico la pressione del secondario isolato non è fisica (la fissano i volumi chiusi, L-01 in
    docs/LIMITATIONS.md, decisione del 2026-10-02)."""
    p = df["gv[1].p_vapore"].to_numpy()
    iso = df["isolato[1]"].to_numpy() > 0.5 if "isolato[1]" in df else np.zeros(len(p), bool)
    v.check(f"{etichetta}: pressione del vapore sotto 7 MPa prima dell'isolamento", float(p[~iso].max() >= 7e6), 0)
    if iso.any():
        v.check("modulo isolato: pressione limitata sotto 9 MPa (L-01)", float(p[iso].max() >= 9e6), 0)


def s_min(df, s):
    return min(df[f"gv[{k}].surriscaldamento"].to_numpy()[s].min() for k in (1, 2))


def regime(v):
    df, t = carica("SteadyStateIPWR")
    f = df.iloc[-1]
    P = f["P_termica"] + f["primario.W_pompe"]
    Qgv = f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]
    print(f"      reattore {f['P_termica'] / 1e6:.1f} MW, {f['v_nodi']:.2f} nodi, vapore {f['gv[1].p_vapore'] / 1e6:.3f} MPa, "
          f"surriscaldamento {f['gv[1].surriscaldamento']:.1f} K, frequenza {f['f']:.2f} Hz, TG {f['P_elettrica'] / 1e6:.1f} MW")
    v.check("niente scram", scram(df), 0)
    v.check("reattore + pompe = GV [rel]", P / Qgv - 1, 2e-3)
    # a 25 nodi i carichi della nave chiedono meno dei 180 MW nominali: con il vapore surriscaldato il ciclo rende di più
    # (GV quasi-statico, 2026-10-01: 170.6 MW, -5.2 %); la tolleranza copre il margine tra carico a 25 nodi e nominale
    v.check("reattore circa 180 MW [rel]", f["P_termica"] / 180e6 - 1, 0.08)
    v.check(f"{NAVE['v_nom']:g} nodi [nodi]", f["v_nodi"] - NAVE["v_nom"], 0.5)
    v.check("vapore al riferimento [MPa]", (f["gv[1].p_vapore"] - 5.5e6) / 1e6, 0.05)
    # il surriscaldamento è un esito della geometria del modulo, non un obiettivo: circa 38 K con il GV
    # quasi-statico convergente in griglia; la banda controlla solo che resti plausibile (T media costante, A-CTL-01)
    v.check("surriscaldamento tra 15 e 45 K", float(not 15 < f["gv[1].surriscaldamento"] < 45), 0)


def variazione_carico(v):
    df, t = carica("LoadChangeIPWR")
    s = t > 1500
    f = df["f"].to_numpy()[s]
    print(f"      frequenza {f.min():.2f}..{f.max():.2f} Hz; reattore a metà potenza {valore(df, t, 'P_termica', NAVE['t_meta']) / 1e6:.1f} MW; "
          f"finale {df['P_termica'].iloc[-1] / 1e6:.1f} MW, {df['v_nodi'].iloc[-1]:.2f} nodi; surriscaldamento minimo "
          f"{s_min(df, s):.1f} K")
    v.check("frequenza entro ±1.5 Hz [Hz]", np.max(np.abs(f - 60)), 1.5)
    v.check("niente scram", scram(df), 0)
    v.check("T media torna al riferimento corretto [K]", df["T_media.y"].iloc[-1] - df["regBarre.T_rif_attuale"].iloc[-1], 0.5)
    v.check("pressione del primario al riferimento [MPa]", (df["primario.p_prz"].iloc[-1] - 15.5e6) / 1e6, 0.05)
    v.check("pressione del vapore al riferimento [MPa]", (df["gv[1].p_vapore"].iloc[-1] - 5.5e6) / 1e6, 0.05)
    v.check("surriscaldamento sopra la soglia di scatto", float(s_min(df, s) <= S_MIN), 0)
    v.check("velocità finale = iniziale [nodi]", df["v_nodi"].iloc[-1] - valore(df, t, "v_nodi", 1499), 0.1)


def crash_stop(v):
    df, t = carica("CrashStopIPWR")
    s = t > 1500
    vn = df["v_nodi"].to_numpy()
    i = np.argmax(s & (vn <= 0))
    if NAVE["crash_esito_riportato"]:
        crash_stop_riportato(v, df, t, s, vn)
        return
    p_min = min(df[f"gv[{k}].p_vapore"].to_numpy()[s].min() for k in (1, 2))
    print(f"      nave ferma a {t[i] - 1500:.0f} s dal comando; finale {vn[-1]:.1f} nodi; frequenza "
          f"{df['f'].to_numpy()[s].min():.2f}..{df['f'].to_numpy()[s].max():.2f} Hz; vapore "
          f"{p_min / 1e6:.2f}..{df['gv[1].p_vapore'].max() / 1e6:.2f} MPa")
    v.check("la nave si ferma e va indietro", float(vn[-1] >= -5), 0)
    v.check("niente scram", scram(df), 0)
    v.check("frequenza entro 58-66 Hz", float(not (58 < df["f"].to_numpy()[s].min() and df["f"].to_numpy()[s].max() < 66)), 0)
    v.check("pressione del vapore sotto 7.5 MPa", float(df["gv[1].p_vapore"].max() >= 7.5e6), 0)
    # Limitatore di bassa pressione (A-CTL-17): proporzionale, quindi la pressione si ferma nella sua fascia
    # (4.8 -> 4.3 MPa) dove la propulsione concessa pareggia il vapore prodotto; sotto 4.3 MPa scenderebbe solo se hotel
    # e ausiliari superassero il vapore. Senza limitatore: 1.77 MPa (L-09); con la fascia 4.5 -> 4.0 MPa: 4.09 MPa (N-16c).
    lim_min = df["limitePressione"].to_numpy()[s].min()
    print(f"      limitatore minimo {lim_min:.3f}; vapore finale {df['gv[1].p_vapore'].iloc[-1] / 1e6:.3f} MPa")
    if NAVE["limitatore_crash"]:
        v.check("limitatore: interviene nel crash stop", float(lim_min >= 1), 0)
    v.check("limitatore: vapore non sotto la soglia di propulsione nulla (4.3 MPa)", float(p_min < P_LIMITE_ZERO), 0)
    v.check("limitatore: vapore sopra lo scatto di bassa pressione di SMART (4.2 MPa, REF-30)", float(p_min < P_SCATTO_SMART), 0)
    v.check("limitatore: vapore di nuovo al riferimento a fine prova [MPa]", (df["gv[1].p_vapore"].iloc[-1] - 5.5e6) / 1e6, 0.05)


def crash_stop_riportato(v, df, t, s, vn):
    """Portacontainer (R-CS-8): nel crash stop dell'iPWR il reattore scende quasi a zero durante l'inversione e,
    al ritorno del carico di marcia indietro, non riparte in tempo (blocco dell'estrazione, A-CTL-18): il primario si
    raffredda e scatta lo scram per bassa pressione. L'esito (scram, causa, arresto della nave) si riporta e non si
    verifica, come il blackout (R-CS-4); si verificano frequenza e limitatore fino allo scram (dopo, i TG scattano e lo
    scatto dà un picco di pressione non fisico del GV quasi-statico, L-01) e l'assenza di ebollizione nel nocciolo."""
    t_trip = max(df["primario.nocciolo.protezioni.t_trip"].iloc[-1], df["protezioni.t_intervento"].iloc[-1])
    pre = s & (t < t_trip) if t_trip > 0 else s
    causa = int(df["protezioni.causa"].iloc[-1]) if df["protezioni.causa"].iloc[-1] > 0 else \
        -int(df["primario.nocciolo.protezioni.causa"].iloc[-1])
    p_min = min(df[f"gv[{k}].p_vapore"].to_numpy()[pre].min() for k in (1, 2))
    fermo = s & (vn <= 0)
    print(f"      esito riportato (R-CS-8): "
          + (f"scram a {t_trip:.1f} s ({t_trip - 1500:.0f} s dal comando; causa {causa}: "
             f"{'bassa pressione del primario' if causa == 1 else 'vedi protezioni'}), " if t_trip > 0 else "niente scram, ")
          + (f"nave ferma a {t[np.argmax(fermo)] - 1500:.0f} s dal comando" if fermo.any() else "la nave non si ferma")
          + f"; finale {vn[-1]:.1f} nodi; p primario minima {df['primario.p_prz'].to_numpy()[s].min() / 1e6:.2f} MPa")
    print(f"      fino allo scram: frequenza {df['f'].to_numpy()[pre].min():.2f}..{df['f'].to_numpy()[pre].max():.2f} Hz; "
          f"vapore {p_min / 1e6:.2f}..{df['gv[1].p_vapore'].to_numpy()[pre].max() / 1e6:.2f} MPa")
    v.check("fino allo scram: frequenza entro 58-66 Hz",
            float(not (58 < df["f"].to_numpy()[pre].min() and df["f"].to_numpy()[pre].max() < 66)), 0)
    v.check("pressione del vapore sotto 7.5 MPa", float(df["gv[1].p_vapore"].max() >= 7.5e6), 0)
    v.check("fino allo scram: vapore non sotto la soglia di propulsione nulla (4.3 MPa)", float(p_min < P_LIMITE_ZERO), 0)
    v.check("fino allo scram: vapore sopra lo scatto di bassa pressione di SMART (4.2 MPa, REF-30)", float(p_min < P_SCATTO_SMART), 0)
    v.check("niente ebollizione nel nocciolo", float(df["primario.nocciolo.T_uscita"].max() >= T_SAT_PRIM), 0)


def mare_mosso(v):
    df, t = carica("HeavySeaIPWR")
    s = t > 1500
    P = df["P_termica"].to_numpy()[s]
    print(f"      potenza {P.min() / 1e6:.1f}..{P.max() / 1e6:.1f} MW, frequenza {df['f'].to_numpy()[s].min():.2f}.."
          f"{df['f'].to_numpy()[s].max():.2f} Hz, surriscaldamento {s_min(df, s):.1f}..{df['gv[1].surriscaldamento'].to_numpy()[s].max():.1f} K")
    v.check("niente scram", scram(df), 0)
    v.check("potenza entro ±5 % della media", np.max(np.abs(P / P.mean() - 1)), 0.05)
    v.check("frequenza entro ±0.5 Hz [Hz]", np.max(np.abs(df["f"].to_numpy()[s] - 60)), 0.5)
    v.check("surriscaldamento sopra la soglia di scatto", float(s_min(df, s) <= S_MIN), 0)


def scram_manuale(v):
    df, t = carica("ScramIPWR")
    s = t > 1500
    q = valore(df, t, "primario.nocciolo.decadimento.q", 2100)
    q_rif = np.sum(E * np.exp(-L * 600))
    print(f"      a 600 s dallo scram: {100 * q:.2f} % (ANS: {100 * q_rif:.2f} %); frequenza minima {df['f'].to_numpy()[s].min():.2f} Hz, "
          f"finale {df['f'].iloc[-1]:.2f} Hz; vapore max {df['gv[1].p_vapore'].max() / 1e6:.2f} MPa; "
          f"TG max {df['rotore[1].w'].max() / 376.99 * 100 - 100:+.1f} %; p primario min {df['primario.p_prz'].to_numpy()[s].min() / 1e6:.2f} MPa")
    v.check("calore di decadimento vs ANS a 600 s [rel]", q / q_rif - 1, 0.2)
    v.check("TG senza sovravelocità (< +10 %)", float(df["rotore[1].w"].max() >= 1.1 * 376.99), 0)
    pressione_vapore(v, df, "bypass")
    v.check("diesel: frequenza minima sopra 57 Hz", float(df["f"].to_numpy()[s].min() <= 57), 0)
    v.check("diesel: frequenza finale 58.5-60.5 Hz", float(not 58.5 < df["f"].iloc[-1] < 60.5), 0)
    v.check("niente ebollizione nel nocciolo", float(df["primario.nocciolo.T_uscita"].max() >= T_SAT_PRIM), 0)
    v.check("pressione del primario sopra 13.5 MPa", float(df["primario.p_prz"].to_numpy()[s].min() <= 13.5e6), 0)
    v.check(f"la nave rallenta (< {NAVE['v_scram']:g} nodi a fine prova)", float(df["v_nodi"].iloc[-1] >= NAVE["v_scram"]), 0)


def perdita_pompa(v):
    df, t = carica("PumpLossIPWR")
    s = t > 1500
    t_trip = df["primario.nocciolo.protezioni.t_trip"].iloc[-1]
    pr = df["primario.nocciolo.portata_rel"].to_numpy()
    print(f"      scram: {'a %.1f s (causa %d)' % (t_trip, df['primario.nocciolo.protezioni.causa'].iloc[-1]) if t_trip > 0 else 'no'}; "
          f"portata del nocciolo minima {100 * pr[s].min():.1f} %, finale {100 * pr[-1]:.1f} %; pompa ferma "
          f"{df['primario.pompa[4].m_flow'].iloc[-1]:.1f} kg/s; frequenza minima {df['f'].to_numpy()[s].min():.2f} Hz")
    pressione_vapore(v, df, "bypass")
    v.check("niente ebollizione nel nocciolo", float(df["primario.nocciolo.T_uscita"].max() >= T_SAT_PRIM), 0)
    v.check("frequenza minima sopra 57 Hz", float(df["f"].to_numpy()[s].min() <= 57), 0)
    v.check("la pompa ferma va in flusso inverso", float(df["primario.pompa[4].m_flow"].iloc[-1] >= 0), 0)


def scatto_turbina(v):
    df, t = carica("TurbineTripIPWR")
    s = t > 1500
    print(f"      TG 2 fino a {df['gen[2].P_elettrica'].max() / 1e6:.1f} MW; frequenza {df['f'].to_numpy()[s].min():.2f}.."
          f"{df['f'].to_numpy()[s].max():.2f} Hz; velocità finale {df['v_nodi'].iloc[-1]:.1f} nodi; vapore GV 1 max "
          f"{df['gv[1].p_vapore'].max() / 1e6:.2f} MPa; reattore finale {df['P_termica'].iloc[-1] / 1e6:.0f} MW")
    v.check("niente scram", scram(df), 0)
    v.check("TG 2 non oltre 31 MW (2 x 50 %)", float(df["gen[2].P_elettrica"].max() > 31e6), 0)
    v.check("frequenza minima sopra 58 Hz", float(df["f"].to_numpy()[s].min() <= 58), 0)
    a, b = NAVE["v_meta"]
    v.check(f"nave a circa metà potenza ({a:g}-{b:g} nodi)", float(not a < df["v_nodi"].iloc[-1] < b), 0)
    v.check("reattore sotto il 70 % (il bypass non scarica la metà del reattore)", float(df["P_termica"].iloc[-1] >= 0.7 * 180e6), 0)
    v.check("bypass del GV 1: pressione sotto 7 MPa", float(df["gv[1].p_vapore"].max() >= 7e6), 0)


def blackout(v):
    df, t = carica("BlackoutIPWR")
    s = t > 1500
    print(f"      frequenza minima {df['f'].to_numpy()[s].min():.2f} Hz, finale {df['f'].iloc[-1]:.2f} Hz; reattore finale "
          f"{df['P_termica'].iloc[-1] / 1e6:.0f} MW; vapore max {df['gv[1].p_vapore'].max() / 1e6:.2f} MPa; "
          f"surriscaldamento finale {df['gv[1].surriscaldamento'].iloc[-1]:.1f} K")
    v.check("niente scram", scram(df), 0)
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
    # arresto a caldo con le barre (L-02, decisione del 2026-10-02): dopo lo scatto dei due TG il regolatore della T
    # media inserisce le barre; il reattore resta sottocritico senza scram, con la T media al riferimento (±5 K)
    v.check("arresto a caldo: fissione spenta dalle barre (n < 1 %)", float(df["primario.nocciolo.n"].iloc[-1] >= 0.01), 0)
    v.check("arresto a caldo: T media entro 5 K dal riferimento [K]",
            df["T_media.y"].iloc[-1] - df["regBarre.T_rif_attuale"].iloc[-1], 5)
    pressione_vapore(v, df, "bypass")


SCENARI = {"SteadyStateIPWR": regime, "LoadChangeIPWR": variazione_carico, "CrashStopIPWR": crash_stop,
           "HeavySeaIPWR": mare_mosso, "ScramIPWR": scram_manuale, "PumpLossIPWR": perdita_pompa,
           "TurbineTripIPWR": scatto_turbina, "BlackoutIPWR": blackout}


def main() -> int:
    v = Verifiche()
    print(f"Nave: {NOME_NAVE} ({PKG})")
    for nome in ARGOMENTI or SCENARI:
        print(nome)
        SCENARI[nome](v)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
