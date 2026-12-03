#!/usr/bin/env python3
"""Confronto con la prova in mare V-C1 di NS Savannah (60 % al carico base, barre ferme; REF-129).

Banco SteamGenerator.Examples.LoopPrimarySteamFlowControl: primario a 2 anelli con i due GV a tubi a U; la portata di
vapore passa dalle valvole di ammissione, comandate da un regolatore PI di portata. Dal pieno carico la portata scende
al 60 % (barre su T media costante), poi a t_prova le barre si fermano e la portata segue la storia relativa della
Fig. V-C1 (chiusura della valvola di propulsione fino al 29 %). Si confrontano grandezze relative o differenze, perché
la scala dell'impianto è diversa (Savannah 74 MWt, 3,9 MPa di vapore a 60 %; qui 180 MWt, 6,3 MPa).
Tre corse:
- coefficienti di reattività della libreria (Reactor.Data.Feedbacks) con lo xeno;
- coefficienti misurati in potenza su Savannah (3,25 ¢/°F, 1,25 ¢/MW; ...Savannah) con lo xeno;
- coefficienti di Savannah senza xeno (...SavannahNoXe): lo stato dello xeno della prova non è noto.
Controlli:
- la portata imposta segue quella di Savannah (il banco fa quello che deve);
- con i coefficienti di Savannah aumento di T media e aumento relativo della pressione del vapore fra 3 e 6 minuti entro
  le bande di confronto (lettura della figura + campo dei coefficienti misurati);
- potenza neutronica: nel modello segue il calore portato dal vapore (bilancio d'energia a T media quasi ferma); in
  Savannah fra 4 e 6 minuti la potenza neutronica relativa supera la portata di vapore relativa del 15-28 % con T media
  ferma, cioè i dati della figura non chiudono il bilancio (taratura della catena Ni a temperatura d'ingresso più alta,
  misura di portata al 30 %, temperatura dell'alimento che scende col carico): lo scarto si riporta, non si verifica;
- con i coefficienti della libreria l'aumento di T media è più grande nel rapporto previsto da difetto di potenza /
  coefficiente di temperatura (meccanismo dell'autoregolazione);
- segni: potenza giù, T media su, pressione del vapore su, livello del pressurizzatore su.

Uso: python3 scripts/test_savannah.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import sys
from pathlib import Path

import numpy as np
import pandas as pd

from sim import Verifiche, run_model

PKG = "SeaCore.SteamGenerator.Examples"
CORSE = {"LoopPrimarySteamFlowControl": "library coefficients, xenon",
         "LoopPrimarySteamFlowControlSavannah": "Savannah coefficients, xenon",
         "LoopPrimarySteamFlowControlSavannahNoXe": "Savannah coefficients, no xenon"}
CSV_SAVANNAH = Path(__file__).resolve().parent / "dati_letteratura" / "savannah" / "savannah_VC1.csv"
T_PROVA = 1500.0  # [s] inizio della prova nel banco (parametro t_prova)
T0_CARTA = 0.10  # [min] inizio della chiusura sulla carta di Savannah
PSI = 6894.757  # [Pa/psi]
P_ATM = 101325.0
# Coefficienti di reattività (REF-129, Part II pp. 147-148: temperatura 3,0-3,5 ¢/°F, potenza 1,0-1,5 ¢/MW, 74 MWt) e della
# libreria (alpha_M = -20 pcm/K, alpha_D = -2,5 pcm/K, Tf - Tm = 356 K a 180 MW, beta = 650 pcm). Aumento di T media per
# unità di potenza relativa persa, a reattività costante: difetto di potenza / coefficiente isotermo.
DT_PIENA_SAVANNAH = 1.25 * 74 / (3.25 * 1.8)  # [K] 15,8 K
DT_PIENA_SAVANNAH_CAMPO = (1.0 * 74 / (3.5 * 1.8), 1.5 * 74 / (3.0 * 1.8))  # [K] 11,7 ... 20,6 K
DT_PIENA_LIBRERIA = 2.5e-5 * 356 / (2.0e-4 + 2.5e-5)  # [K] 39,6 K
TEMPI_CONFRONTO = np.arange(0.5, 6.01, 0.5)  # [min dalla carta] punti letti direttamente (righe intermedie interpolate)


def savannah() -> pd.DataFrame:
    """Fig. V-C1 in grandezze relative: t [s dalla chiusura], vapore e potenza / iniziali, ΔT media [K], Δp vapore /
    p assoluta iniziale, Δp pressurizzatore [kPa], Δ livello del pressurizzatore [m]."""
    d = pd.read_csv(CSV_SAVANNAH, comment="#")
    d0 = d.iloc[0]
    pv = d["p_vapore_psig"] * PSI + P_ATM
    return pd.DataFrame({"t_min": d["t_min"], "t": (d["t_min"] - T0_CARTA) * 60,
                         "vapore": d["portata_vapore_klbh"] / d0["portata_vapore_klbh"],
                         "potenza": d["ni_pct_fs"] / d0["ni_pct_fs"],
                         "dT": (d["tavg_F"] - d0["tavg_F"]) / 1.8,
                         "dp_vapore": pv / pv.iloc[0] - 1,
                         "dp_prz": (d["p_prz_psig"] - d0["p_prz_psig"]) * PSI / 1e3,
                         "dlivello": (d["livello_prz_in"] - d0["livello_prz_in"]) * 0.0254})


def modello(df: pd.DataFrame, t: np.ndarray) -> pd.DataFrame:
    """Stesse grandezze relative dal banco, agli istanti t [s dalla chiusura]; riferimento: 1 s prima della prova."""
    df = df.drop_duplicates("time", keep="last")
    a = lambda c, tt: np.interp(tt, df["time"].to_numpy(), df[c].to_numpy())  # noqa: E731
    tt = T_PROVA + np.asarray(t, dtype=float)
    r = T_PROVA - 1
    pv = "gv[1].p_vapore"
    return pd.DataFrame({"t": t, "vapore": a("m_vapore", tt) / a("m_vapore", r),
                         "potenza": a("primario.nocciolo.n", tt) / a("primario.nocciolo.n", r),
                         "dT": a("T_media.y", tt) - a("T_media.y", r),
                         "dp_vapore": a(pv, tt) / a(pv, r) - 1,
                         "dp_prz": (a("primario.p_prz", tt) - a("primario.p_prz", r)) / 1e3,
                         "dlivello": a("primario.pressurizzatore.livello", tt) - a("primario.pressurizzatore.livello", r),
                         "P_termica [MW]": a("primario.P_termica", tt) / 1e6})


def confronto(sim: dict) -> dict:
    """{corsa: DataFrame} con Savannah e modello agli istanti letti direttamente sulla figura."""
    sv = savannah()
    sv = sv[np.isclose(sv["t_min"].to_numpy()[:, None], TEMPI_CONFRONTO).any(axis=1)].reset_index(drop=True)
    return {k: (sv, modello(df, sv["t"].to_numpy())) for k, df in sim.items()}


def finale(sv: pd.DataFrame, m: pd.DataFrame) -> dict:
    """Valori nella seconda metà della prova (3-6 min della carta, dove Savannah è quasi a regime)."""
    s = sv["t_min"] >= 3.0
    return {g: (sv[g][s].mean(), m[g][s].mean()) for g in ("potenza", "dT", "dp_vapore", "vapore")}


def sbilancio(df: pd.DataFrame, t0: float, t1: float) -> float:
    """Potenza neutronica relativa / calore del vapore relativo - 1, media fra t0 e t1 [s dalla chiusura]."""
    df = df.drop_duplicates("time", keep="last")
    a = lambda c, tt: np.interp(tt, df["time"].to_numpy(), df[c].to_numpy())  # noqa: E731
    tt = T_PROVA + np.linspace(t0, t1, 25)
    r = T_PROVA - 1
    q = a("Q_vapore[1]", tt) + a("Q_vapore[2]", tt)
    q0 = a("Q_vapore[1]", r) + a("Q_vapore[2]", r)
    return float(np.mean(a("primario.nocciolo.n", tt) / a("primario.nocciolo.n", r) / (q / q0)) - 1)


def sbilancio_savannah(sv: pd.DataFrame) -> float:
    """Savannah: potenza neutronica relativa / portata di vapore relativa - 1, media fra 4 e 6 minuti della carta."""
    s = sv["t_min"] >= 4.0
    return float((sv["potenza"][s] / sv["vapore"][s]).mean() - 1)


def controlli(v, ris, sim):
    """Controlli del confronto su {corsa: (savannah, modello)} e {corsa: DataFrame} (stessi nel test e nel notebook)."""
    for k, (sv, m) in ris.items():
        dopo = sv["t_min"] >= 1.0  # dopo il primo minuto la valvola ha finito la manovra principale
        v(f"{CORSE[k]}: steam flow follows Savannah (max |Δ| relative)", float(np.abs(m["vapore"] - sv["vapore"])[dopo].max()), 0.03)
        f = finale(sv, m)
        v(f"{CORSE[k]}: signs (power down, Tavg up, steam pressure up, pressurizer level up)",
          float(not (f["potenza"][1] < 1 and f["dT"][1] > 0 and f["dp_vapore"][1] > 0 and m["dlivello"].iloc[-1] > 0)), 0)
    for k in ("LoopPrimarySteamFlowControlSavannah", "LoopPrimarySteamFlowControlSavannahNoXe"):
        sv, m = ris[k]
        f = finale(sv, m)
        # banda di T media: campo dei coefficienti misurati (±30 % attorno al valore centrale) più 0,3 K di lettura
        v(f"{CORSE[k]}: Tavg rise 3-6 min vs Savannah [K]", f["dT"][1] - f["dT"][0], 0.3 * f["dT"][0] + 0.3)
        # potenza neutronica = calore portato dal vapore (relativi), a regime nella seconda metà della prova
        v(f"{CORSE[k]}: model energy balance, neutron power / steam heat 4-6 min [rel]",
          sbilancio(sim[k], 240, 360), 0.05)
        v(f"{CORSE[k]}: relative steam-pressure rise 3-6 min vs Savannah", f["dp_vapore"][1] - f["dp_vapore"][0],
          0.4 * f["dp_vapore"][0])
    # meccanismo: a reattività costante ΔT media ≈ ΔT_piena x (calo di potenza relativo alla piena potenza); il rapporto
    # fra libreria e Savannah è quello di DT_PIENA (stesso calo di potenza imposto dal vapore)
    dT_lib = finale(*ris["LoopPrimarySteamFlowControl"])["dT"][1]
    dT_sav = finale(*ris["LoopPrimarySteamFlowControlSavannahNoXe"])["dT"][1]
    v("Tavg rise library / Savannah coefficients = ratio of power defect / temperature coefficient [rel]",
      (dT_lib / dT_sav) / (DT_PIENA_LIBRERIA / DT_PIENA_SAVANNAH) - 1, 0.25)


def main() -> int:
    v = Verifiche()
    sim = {k: run_model(f"{PKG}.{k}") for k in CORSE}
    ris = confronto(sim)
    for k, (sv, m) in ris.items():
        print(f"{CORSE[k]}")
        print("  t[min]  vapore sim/sav   potenza sim/sav   ΔT [K] sim/sav   Δp_v/p sim/sav   Δp_prz [kPa] sim/sav")
        for i in range(len(sv)):
            print(f"  {sv['t_min'][i]:5.2f}   {m['vapore'][i]:.3f}/{sv['vapore'][i]:.3f}    {m['potenza'][i]:.3f}/"
                  f"{sv['potenza'][i]:.3f}      {m['dT'][i]:5.2f}/{sv['dT'][i]:5.2f}     {m['dp_vapore'][i]:.3f}/"
                  f"{sv['dp_vapore'][i]:.3f}      {m['dp_prz'][i]:6.0f}/{sv['dp_prz'][i]:6.0f}")
    print(f"ΔT media per piena potenza persa: Savannah {DT_PIENA_SAVANNAH:.1f} K (campo {DT_PIENA_SAVANNAH_CAMPO[0]:.1f}-"
          f"{DT_PIENA_SAVANNAH_CAMPO[1]:.1f}), libreria {DT_PIENA_LIBRERIA:.1f} K")
    sv = ris["LoopPrimarySteamFlowControlSavannah"][0]
    for k, (sv_k, m) in ris.items():
        f = finale(sv_k, m)
        print(f"riportato, {CORSE[k]}: potenza neutronica relativa 3-6 min {f['potenza'][1]:.3f} (Savannah "
              f"{f['potenza'][0]:.3f}); T media a 1 min {m['dT'][1]:.1f} K (Savannah {sv_k['dT'][1]:.1f} K)")
    print(f"riportato: Savannah, potenza neutronica / portata di vapore 4-6 min = 1 {sbilancio_savannah(sv):+.2f} con T "
          f"media ferma (i dati non chiudono il bilancio d'energia)")
    controlli(v.check, ris, sim)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
