#!/usr/bin/env python3
"""Verifica incrociata (code-to-code) di SeaCore contro la libreria TANDEM v1.1 sugli stessi problemi.

TANDEM (REF-135, REF-136) è la libreria Modelica del progetto Euratom TANDEM per i sistemi energetici ibridi con SMR;
il suo NSSS di riferimento è l'E-SMR (PWR integrale da 540 MWt). Non ha dati sperimentali: il confronto è una
verifica, non una validazione. I banchi sono in scripts/confronto_tandem/: CrossCheckTD (componenti TANDEM, con la
ThermoPower 3.2 distribuita con TANDEM e la MSL 4.0.0) e CrossCheckSC (SeaCore), con gli stessi dati E-SMR. Le due
librerie non si caricano mai insieme: ogni lato gira in una sessione omc separata e il confronto è sui CSV. TANDEM non
fa parte del repository: lo script la clona in build/tandem/ al commit fissato qui sotto (licenza BSD-3 modificata).
TANDEM è provata dagli autori solo in Dymola: dove serve per farla girare in omc, le modifiche stanno nei banchi
(modificatori), mai nei file di TANDEM, e sono scritte qui.

Banchi e riferimenti. Le tolleranze discendono dalla natura del riferimento: dove le due librerie risolvono le stesse
equazioni con gli stessi dati, lo scarto atteso è quello del solutore (Tolerance 1e-8), e la tolleranza è 100 volte
quella del solutore.
- Kinetics: cinetica puntiforme E-SMR a 6 e 8 gruppi (Data.Core.Neutronics di TANDEM), gradini di reattività di
  +0.1 $ e -0.5 $ a 1 s, senza retroazioni. Riferimento esatto: cinetica_esatta di test_neutronics.py (sistema
  lineare, autovalori). Controlli: n(t)/n_esatta - 1 per ciascuna libreria e TANDEM/SeaCore - 1, 1e-6.
  TANDEM con initOpt = fixedState (N = Nstart, precursori in equilibrio): con steadyState impone der(N) = 0 e
  der(D) = 0 a reattività nulla, un sistema singolare (ampiezza indeterminata) che omc non risolve.
- Xenon: cinetica a 6 gruppi con la catena I-135/Xe-135 di TANDEM (rese, costanti di decadimento, sezione d'urto,
  nu e Sigma_f dell'E-SMR; flusso nominale phi0 = P0/(Sigma_f V_comb w_F) come in TANDEM) e una retroazione Doppler
  algebrica (400 K di temperatura efficace del combustibile per unità di potenza, -2 pcm/K), gradino delle barre di
  -100 pcm a 1 h, 72 h. Stesse equazioni (reattività dello xeno -sigma_X X/(nu Sigma_f) riferita al valore iniziale):
  potenza relativa 1e-6, reattività dello xeno e Doppler 1e-3 pcm.
- Core: nocciolo E-SMR completo (TANDEM Core: 10 nodi assiali x 5 radiali, conducibilità di UO2, elio e M5 funzione
  della temperatura, Doppler sulla temperatura di Rowlands; SeaCore Reactor.Core: 10 nodi assiali, combustibile
  concentrato) con portata e temperatura d'ingresso imposte, 6 gruppi, senza xeno né calore di decadimento; gradino di
  -5 K della temperatura d'ingresso a 10 s e di -50 pcm delle barre a 300 s. Qui i modelli del combustibile sono
  diversi, e le tolleranze sono state fissate dopo il primo confronto (2026-12-01) come guardie di regressione sulle
  differenze spiegate, non come criteri di accettazione a priori:
  - regime iniziale: temperatura d'uscita (bilancio di energia in entrambe) 0.01 K;
  - Core, UA secante tarato sul regime TANDEM (T_Rowlands - T_refrigerante = 393.35 K a 540 MW): la potenza dopo il
    gradino d'ingresso è più alta dell'1 % e il salto delle barre del 7.6 %, perché in TANDEM la resistenza termica
    differenziale della barretta è 1.14 volte quella secante (conducibilità funzione della temperatura). Si stampano;
  - CoreDiff, UA dalla resistenza differenziale di TANDEM tra n = 1 e n = 1.175 (tarata sul gradino d'ingresso): potenze
    di regime 0.2 % e salto delle barre (verifica indipendente) 2 %;
  - CoreDiffPellet, come CoreDiff con la sola capacità delle pastiglie (in TANDEM la guaina si scalda oltre il gap):
    picco di potenza dopo il gradino d'ingresso 5 % (residuo: dinamica radiale a 5 nodi), scarto quadratico medio
    della potenza relativa 0.005.
  Il lato TANDEM gira con -noHomotopyOnFirstTry e la cinetica con initOpt = fixedState.

Livello 2, NSSS completo (circa 15 min). TANDEM: Test_NSSSsimple_fluid (E-SMR, regolazioni NSSSctrl_ex2, alimento
240 kg/s a 694.3 kJ/kg e 4.5 MPa) con la rampa d'alimento del test (-20 % in 900 s) spostata da 100 s a 1000 s, perché
a t = 0 il regolatore di Tavg è fuori dalla zona morta e i riscaldatori proporzionali sono accesi. SeaCore: la classe
Primary.IntegralPrimary con i dati E-SMR, due settori del GV (3 dei 6 GV compatti di TANDEM ciascuno: lato mantello
Dittus-Boelter, piastre PlaneWall, canali Pipe con il coefficiente costante di TANDEM, 15 kW/m2 K), le regolazioni di
TANDEM copiate con blocchi MSL, il combustibile concentrato del livello 1 (CoreDiffPellet). Il GV compatto di TANDEM
accoppia i volumi con la topologia ShellAndTube di ThermoPower, che ignora Ntp = 1 e dà lo zig-zag di due passaggi
{2,3,6,7,10,9,8,5,4,1}: SeaCore usa lo stesso accoppiamento (zigzag), NSSSCounterflow il vero controcorrente.
Tolleranze fissate dopo il primo confronto (2026-12-01), come guardie di regressione sulle differenze spiegate:
  - NSSS (stesso coefficiente di TANDEM, 10 volumi): il primario parte 8.7 K più caldo (temperatura del volume upwind
    contro la media di ThermoPower nei tratti monofase del secondario); lo stato finale (192 kg/s, Tavg al bordo della
    zona morta in entrambi) dà la potenza, che si stampa; NSSSCounterflow misura l'effetto dello zig-zag di TANDEM;
  - NSSSCal (coefficiente del secondario x 1.64 e attrito del GV tarati sullo stato iniziale di TANDEM): su tutti i
    2200 s potenza relativa 0.01, Tavg 0.3 K, temperature d'ingresso e d'uscita del nocciolo 0.3 K, pressione del
    pressurizzatore 0.5 bar, potenza finale 0.5 %; il livello del pressurizzatore non si confronta: in TANDEM lo spray
    è una sorgente di massa esterna (msp entra nel bilancio senza uscire dal primario), in SeaCore viene dalla
    mandata delle pompe. Si controlla che la massa di spray di TANDEM spieghi la differenza di livello entro il 30 %.
  - --griglia (ore): NSSS40 nelle due librerie (40 volumi per lato del GV, stesso zig-zag): scarto della potenza finale
    a 10 volumi / scarto a 40 >= 3 (primo ordine: 4) per SeaCore contro TANDEM a 10 volumi; si stampano gli stati
    iniziali di TANDEM a 10 e 40 volumi (anche TANDEM a 10 volumi non è a convergenza).

Uso: python3 scripts/test_crosscheck_tandem.py [--riusa] [--griglia]
     (--riusa: usa i CSV già in build/confronto_tandem/)
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
import pandas as pd

from sim import Verifiche
from test_neutronics import cinetica_esatta

ROOT = Path(__file__).resolve().parent.parent
BANCHI = ROOT / "scripts" / "confronto_tandem"
OUT = ROOT / "build" / "confronto_tandem"
TD = ROOT / "build" / "tandem"
TD_URL = "https://gitlab.pam-retd.fr/tandem/tandem.git"
TD_COMMIT = "dc0fae77dca38d45265b3d7dcc3244e9bde1d898"  # release v1.1, 2025-04-01
MODELLI = {"td": ["Kinetics", "Xenon", "Core", "NSSS"],
           "sc": ["Kinetics", "Xenon", "Core", "CoreDiff", "CoreDiffPellet", "NSSS", "NSSSCounterflow", "NSSSCal"]}
GRIGLIA = {"td": ["NSSS40"], "sc": ["NSSS40"]}  # 40 volumes per SG side: hours (TANDEM about 0.5 h, SeaCore up to 3 h)
FILTRO_NSSS = ("time|n|Tavg|T_ingresso|T_uscita|p_prz|livello_prz|m_flow_nocciolo|m_flow_alimento|h_vapore|T_vapore|"
               "Q_gv|rho_barre_pcm|Q_riscaldatori|m_flow_spray|rhoD_pcm|rhoM_pcm|rhoXe_pcm|T_mod|T_comb")

# Dati cinetici E-SMR (TANDEM, Data.Core.Neutronics): frazioni relative, costanti di decadimento, beta, Lambda
GRUPPI = {
    6: (np.array([0.0275, 0.1688, 0.1591, 0.4491, 0.1478, 0.0477]),
        np.array([0.0125, 0.0314, 0.1102, 0.3209, 1.328, 3.01]), 605.33e-5, 17.74e-6),
    8: (np.array([0.0297, 0.144, 0.0847, 0.1892, 0.3204, 0.1078, 0.0901, 0.0341]),
        np.array([0.0125, 0.0283, 0.0425, 0.133, 0.2925, 0.6665, 1.6348, 3.5546]), 717.962e-5, 15.6672e-6),
}


def prepara_tandem() -> None:
    if not (TD / "TANDEM" / "package.mo").exists():
        subprocess.run(["git", "clone", "--no-checkout", TD_URL, str(TD)], check=True)
    subprocess.run(["git", "-C", str(TD), "checkout", "-q", TD_COMMIT], check=True)


def simula(lato: str, griglia: bool = False) -> subprocess.Popen:
    """Lancia i banchi di un lato ('td' o 'sc') in una sessione omc separata; restituisce il processo."""
    d = OUT / lato
    d.mkdir(parents=True, exist_ok=True)
    if lato == "td":
        carica = ['loadModel(Modelica, {"4.0.0"}); getErrorString();',
                  f'loadFile("{TD / "SupportingLibraries" / "ThermoPower" / "package.mo"}", uses=false); getErrorString();',
                  f'loadFile("{TD / "TANDEM" / "package.mo"}", uses=false); getErrorString();',
                  f'loadFile("{BANCHI / "CrossCheckTD.mo"}", uses=false); getErrorString();']
        pkg = "CrossCheckTD"
    else:
        carica = ['loadModel(Modelica, {"4.0.0"}); getErrorString();',
                  f'loadFile("{ROOT / "src" / "SeaCore" / "package.mo"}"); getErrorString();',
                  f'loadFile("{BANCHI / "CrossCheckSC.mo"}"); getErrorString();']
        pkg = "CrossCheckSC"
    righe = carica + [f'cd("{d}");']
    flag = ', simflags="-noHomotopyOnFirstTry"' if lato == "td" else ""
    modelli = MODELLI[lato] + (GRIGLIA[lato] if griglia else [])
    for m in modelli:
        filtro = f', variableFilter="{FILTRO_NSSS}"' if m.startswith("NSSS") else ""
        righe += [f'simulate({pkg}.{m}, outputFormat="csv"{flag}{filtro}); getErrorString();']
    (d / "run.mos").write_text("\n".join(righe) + "\n")
    return subprocess.Popen(["omc", "run.mos"], cwd=d, stdout=open(d / "run.log", "w"), stderr=subprocess.STDOUT)


def controlla(lato: str, griglia: bool = False) -> None:
    pkg = "CrossCheckTD" if lato == "td" else "CrossCheckSC"
    d = OUT / lato
    for m in MODELLI[lato] + (GRIGLIA[lato] if griglia else []):
        if not (d / f"{pkg}.{m}_res.csv").exists():
            print((d / "run.log").read_text()[-3000:])
            sys.exit(f"FAIL: {pkg}.{m} non ha prodotto il CSV (log in {d / 'run.log'})")


def leggi(lato: str, modello: str) -> pd.DataFrame:
    pkg = "CrossCheckTD" if lato == "td" else "CrossCheckSC"
    df = pd.read_csv(OUT / lato / f"{pkg}.{modello}_res.csv")
    df.columns = [c.strip().strip('"') for c in df.columns]
    return df.drop_duplicates("time", keep="last").reset_index(drop=True)


def su(df: pd.DataFrame, col: str, t: np.ndarray) -> np.ndarray:
    return np.interp(t, df["time"].to_numpy(), df[col].to_numpy())


def confronta(check, griglia: bool = False, stampa=print) -> dict:
    """Confronti sui CSV di build/confronto_tandem/: chiama check(nome, errore, tolleranza) per ogni controllo e
    restituisce le grandezze riassuntive (le usa notebooks/01_component_verification.ipynb, §10)."""
    print = stampa  # noqa: A001 (the notebook passes a silent function)
    m = {"cinetica": 0.0, "nocciolo": {}, "nsss": {}, "tarato": {}}
    print("Cinetica puntiforme E-SMR (gradini a 1 s, senza retroazioni)")
    a, b = leggi("td", "Kinetics"), leggi("sc", "Kinetics")
    t = a["time"].to_numpy()
    dopo = t > 1.05  # the step is recorded on slightly different rows in the two files
    for g, (frazioni, lam, beta, Lambda) in GRUPPI.items():
        for segno, dollari in (("p", 0.1), ("n", -0.5)):
            col = f"n{g}{segno}"
            esatta, _ = cinetica_esatta(t[dopo] - 1, dollari*beta, frazioni, lam, beta, Lambda)
            n_td, n_sc = a[col].to_numpy()[dopo], su(b, col, t[dopo])
            print(f"      {g} gruppi, {dollari:+.1f} $: n(60 s) = {n_td[-1]:.8f} (TANDEM) {n_sc[-1]:.8f} (SeaCore) "
                  f"{esatta[-1]:.8f} (esatta)")
            e_td, e_sc = np.max(np.abs(n_td/esatta - 1)), np.max(np.abs(n_sc/esatta - 1))
            m["cinetica"] = max(m["cinetica"], e_td, e_sc)
            check(f"cinetica {g} gruppi {dollari:+.1f} $: TANDEM / esatta - 1", e_td, 1e-6)
            check(f"cinetica {g} gruppi {dollari:+.1f} $: SeaCore / esatta - 1", e_sc, 1e-6)
            check(f"cinetica {g} gruppi {dollari:+.1f} $: SeaCore / TANDEM - 1", np.max(np.abs(n_sc/n_td - 1)), 1e-6)

    print("Xeno con Doppler algebrico (barre -100 pcm a 1 h, 72 h)")
    a, b = leggi("td", "Xenon"), leggi("sc", "Xenon")
    t = a["time"].to_numpy()
    i = int(np.argmin(a["n"].to_numpy()))
    print(f"      minimo della potenza {a['n'].iloc[i]:.4f} a {t[i]/3600:.2f} h (TANDEM), "
          f"{su(b, 'n', t[i:i+1])[0]:.4f} (SeaCore); reattività dello xeno da {a['rhoXe_pcm'].min():.1f} a "
          f"{a['rhoXe_pcm'].max():.1f} pcm")
    m["xeno_n"] = np.max(np.abs(su(b, "n", t) - a["n"].to_numpy()))
    m["xeno_pcm"] = max(np.max(np.abs(su(b, c, t) - a[c].to_numpy())) for c in ("rhoXe_pcm", "rhoD_pcm"))
    check("xeno: potenza relativa SeaCore - TANDEM", m["xeno_n"], 1e-6)
    for col, nome in (("rhoXe_pcm", "reattività dello xeno"), ("rhoD_pcm", "reattività Doppler")):
        check(f"xeno: {nome} SeaCore - TANDEM [pcm]", np.max(np.abs(su(b, col, t) - a[col].to_numpy())), 1e-3)

    print("Nocciolo E-SMR (ingresso -5 K a 10 s, barre -50 pcm a 300 s)")
    a = leggi("td", "Core")
    t = a["time"].to_numpy()
    nominale, dopo_ingresso, dopo_barre = 9.9, 299.9, 599.9
    def n_td(tq):
        return su(a, "n", np.array([tq]))[0]
    picco_td = a["n"][(t > 10) & (t < 300)].max()
    print(f"      TANDEM: n = {n_td(dopo_ingresso):.4f} dopo il gradino d'ingresso (picco {picco_td:.4f}), "
          f"{n_td(dopo_barre):.4f} dopo le barre; T_Rowlands {su(a, 'T_comb', np.array([nominale]))[0]:.2f} K a regime")
    for nome in ("Core", "CoreDiff", "CoreDiffPellet"):
        b = leggi("sc", nome)
        def n_sc(tq):
            return su(b, "n", np.array([tq]))[0]
        r1, r2 = n_sc(dopo_ingresso)/n_td(dopo_ingresso) - 1, n_sc(dopo_barre)/n_td(dopo_barre) - 1
        salto = (n_sc(dopo_barre) - n_sc(dopo_ingresso))/(n_td(dopo_barre) - n_td(dopo_ingresso)) - 1
        tb = b["time"].to_numpy()
        picco = b["n"][(tb > 10) & (tb < 300)].max()/picco_td - 1
        rms = float(np.sqrt(np.mean((su(b, "n", t) - a["n"].to_numpy())**2)))
        print(f"      {nome}: potenza {r1:+.2%} dopo l'ingresso, {r2:+.2%} dopo le barre; salto delle barre {salto:+.2%}; "
              f"picco {picco:+.2%}; scarto quadratico medio di n {rms:.4f}")
        m["nocciolo"][nome] = {"ingresso": r1, "barre": r2, "salto": salto, "picco": picco, "rms": rms}
        if nome == "Core":
            dT = su(b, "T_uscita", np.array([nominale]))[0] - su(a, "T_uscita", np.array([nominale]))[0]
            check("nocciolo a regime: temperatura d'uscita SeaCore - TANDEM [K]", dT, 1e-2)
        elif nome == "CoreDiff":
            check("nocciolo, UA differenziale: potenza dopo il gradino d'ingresso [rel]", r1, 2e-3)
            check("nocciolo, UA differenziale: potenza dopo le barre [rel]", r2, 2e-3)
            check("nocciolo, UA differenziale: salto di potenza delle barre [rel]", salto, 2e-2)
        else:
            check("nocciolo, UA differenziale e pastiglie: picco dopo il gradino d'ingresso [rel]", picco, 5e-2)
            check("nocciolo, UA differenziale e pastiglie: scarto quadratico medio di n", rms, 5e-3)

    print("NSSS E-SMR (rampa d'alimento -20 % in 900 s da 1000 s)")
    a = leggi("td", "NSSS")
    t = np.arange(0.0, 2200.5, 1.0)
    def at(df, col, tq=t):
        return su(df, col, np.atleast_1d(tq))
    fine = 2200.0
    print(f"      TANDEM: Tavg {at(a, 'Tavg', 0)[0]:.2f} K a t = 0, {at(a, 'Tavg', 999)[0]:.2f} K prima della rampa; "
          f"n {at(a, 'n', 999)[0]:.4f} -> {at(a, 'n', fine)[0]:.4f}; pressione massima {a['p_prz'].max()/1e5:.2f} bar; "
          f"barre {at(a, 'rho_barre_pcm', 999)[0]:.1f} -> {at(a, 'rho_barre_pcm', fine)[0]:.1f} pcm")
    scarti = {}
    for nome in ("NSSS", "NSSSCounterflow") + (("NSSS40",) if griglia else ()):
        b = leggi("sc", nome)
        scarti[nome] = at(b, "n", fine)[0]/at(a, "n", fine)[0] - 1
        print(f"      {nome} (coefficiente di TANDEM): Tavg {at(b, 'Tavg', 0)[0]:.2f} K a t = 0; potenza finale "
              f"{at(b, 'n', fine)[0]:.4f} ({scarti[nome]:+.2%}); entalpia del vapore {at(b, 'h_vapore', fine)[0]/1e3:.1f} "
              f"kJ/kg (TANDEM {at(a, 'h_vapore', fine)[0]/1e3:.1f})")
    m["nsss"] = dict(scarti)
    print(f"      controcorrente invece dello zig-zag di TANDEM: potenza finale {scarti['NSSSCounterflow'] - scarti['NSSS']:+.2%}")
    if griglia:
        m["richardson"] = scarti["NSSS40"] + (scarti["NSSS40"] - scarti["NSSS"])/3
        print(f"      Richardson (primo ordine) sulla potenza finale: scarto {m['richardson']:+.2%}")
        check("NSSS, stesso coefficiente: scarto a 10 volumi / scarto a 40 >= 3 (converge)",
                max(0.0, 3 - abs(scarti["NSSS"]/scarti["NSSS40"])), 0)
    b = leggi("sc", "NSSSCal")
    for col, nome, tol, scala in (("n", "potenza relativa", 1e-2, 1), ("Tavg", "Tavg [K]", 0.3, 1),
                                  ("T_ingresso", "T ingresso nocciolo [K]", 0.3, 1),
                                  ("T_uscita", "T uscita nocciolo [K]", 0.3, 1), ("p_prz", "pressione [bar]", 0.5, 1e-5)):
        dmax = float(np.max(np.abs(at(b, col) - at(a, col))))*scala
        m["tarato"][col] = dmax
        check(f"NSSS tarato: {nome}, scarto massimo su 2200 s", dmax, tol)
    m["tarato"]["fine"] = at(b, "n", fine)[0]/at(a, "n", fine)[0] - 1
    m["tarato"]["p_max"], m["p_max_td"] = b["p_prz"].max()/1e5, a["p_prz"].max()/1e5
    m["tarato"]["barre"] = at(b, "rho_barre_pcm", fine)[0] - at(b, "rho_barre_pcm", 999)[0]
    m["barre_td"] = at(a, "rho_barre_pcm", fine)[0] - at(a, "rho_barre_pcm", 999)[0]
    check("NSSS tarato: potenza finale [rel]", m["tarato"]["fine"], 5e-3)
    print(f"      NSSS tarato: pressione massima {b['p_prz'].max()/1e5:.2f} bar (TANDEM {a['p_prz'].max()/1e5:.2f}); "
          f"barre durante la rampa {at(b, 'rho_barre_pcm', fine)[0] - at(b, 'rho_barre_pcm', 999)[0]:.1f} pcm "
          f"(TANDEM {at(a, 'rho_barre_pcm', fine)[0] - at(a, 'rho_barre_pcm', 999)[0]:.1f})")
    for col, nome in (("rhoD_pcm", "Doppler"), ("rhoM_pcm", "moderatore"), ("rhoXe_pcm", "xeno")):
        print(f"        {nome}: {at(b, col, fine)[0] - at(b, col, 999)[0]:+.1f} pcm (TANDEM "
              f"{at(a, col, fine)[0] - at(a, col, 999)[0]:+.1f})")
    # Livello: TANDEM aggiunge la massa dello spray dall'esterno
    dopo = t >= 999
    spray_td = float(np.trapz(at(a, "m_flow_spray")[dopo], t[dopo]))
    d_liv = (at(a, "livello_prz", fine)[0] - at(a, "livello_prz", 999)[0]) - (at(b, "livello_prz", fine)[0] - at(b, "livello_prz", 999)[0])
    import math
    previsto = spray_td/(595.0*math.pi*3.65**2/4)  # liquido saturo a 15.15 MPa, sezione del pressurizzatore di TANDEM
    print(f"      livello del pressurizzatore: aumento {d_liv*100:.1f} cm più alto in TANDEM; spray di TANDEM {spray_td:.0f} kg "
          f"(massa esterna) = {previsto*100:.1f} cm")
    m["spray_kg"], m["d_livello"], m["livello_spray"] = spray_td, d_liv, previsto
    check("NSSS tarato: differenza di livello spiegata dallo spray esterno di TANDEM [rel]", previsto/d_liv - 1, 0.3)
    if griglia:
        a40 = leggi("td", "NSSS40")
        print(f"      TANDEM a 40 volumi: Tavg {at(a40, 'Tavg', 0)[0]:.2f} K a t = 0 (10 volumi {at(a, 'Tavg', 0)[0]:.2f}); "
              f"potenza finale {at(a40, 'n', fine)[0]:.4f} (10 volumi {at(a, 'n', fine)[0]:.4f})")
        m["td40"] = at(a40, "n", fine)[0]/at(a, "n", fine)[0] - 1
    return m


def main() -> int:
    v = Verifiche()
    griglia = "--griglia" in sys.argv
    if "--riusa" not in sys.argv:
        prepara_tandem()
        processi = [simula("td", griglia), simula("sc")]
        for pr in processi:
            pr.wait()
    controlla("td", griglia)
    controlla("sc", griglia)
    confronta(v.check, griglia)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
