#!/usr/bin/env python3
"""Mappatura dello stato stazionario della nave in funzione del fattore di carico del reattore.

Simula Plant.Examples.LoadMap (scala discendente di 10 velocità degli assi, plateau di 2400 s, xeno
all'equilibrio istantaneo) e, per ogni plateau, prende le medie sugli ultimi 200 s. Scrive la tabella
build/mappatura_regime.csv (una riga per punto, ordinata per fattore di carico LF = P_termica/180 MW).

Controlli:
- regime: negli ultimi 300 s di ogni plateau la variazione relativa di potenza termica, T media, pressione del
  primario, pressione del vapore e velocità della nave è sotto 1e-3;
- T media al riferimento del programma (280 °C a vuoto, 295 °C a pieno carico, ± 0.5 K) e pressione del primario
  a 15.5 MPa (le regolazioni le tengono); bypass al condensatore chiuso (il reattore segue il carico);
- bilancio di energia a ogni punto: reattore + pompe = turbine + calore al mare (entro 1e-3 della potenza nominale);
- LF e velocità della nave crescono con la velocità degli assi.

Uso: python3 scripts/mappatura_regime.py [--riusa]   (--riusa: non risimula se il CSV della simulazione esiste)
"""
import subprocess
import sys

import numpy as np
import pandas as pd

from sim import ROOT, Verifiche

MOD = "SeaCore.Plant.Examples.LoadMap"
T_FINE = [3900 + k * 2520 for k in range(10)]
X_ASSI = [1.0, 0.95, 0.9, 0.85, 0.78, 0.7, 0.6, 0.5, 0.4, 0.28]
P_NOM = 180e6
T_SAT_PRIMARIO = 617.94  # K, saturazione a 15.5 MPa (la pressione del primario è regolata)

# nome nella tabella: variabile del modello (senza il prefisso "impianto.")
VARIABILI = {
    "P_termica_W": "P_termica",
    "n_fissione": "primario.nocciolo.n",
    "estrazione_barre": "primario.nocciolo.barre.z",
    "rho_xeno": "primario.nocciolo.xeno.rho_Xe",
    "T_ingresso_K": "primario.nocciolo.T_ingresso",
    "T_uscita_K": "primario.nocciolo.T_uscita",
    "T_media_K": "T_media.y",
    "T_media_rif_K": "regBarre.T_rif_attuale",
    "T_combustibile_K": "primario.nocciolo.T_combustibile",
    "p_primario_Pa": "primario.p_prz",
    "livello_pressurizzatore_m": "primario.pressurizzatore.livello",
    "portata_anello_kg_s": "primario.m_flow_anelli[1]",
    "P_pompa_primario_W": "primario.W_pompe[1]",
    "T_uscita_GV_primario_K": "primario.anello1.gvDiscesa.medium[5].T",
    "p_vapore_Pa": "gv[1].p_vapore",
    "T_sat_vapore_K": "gv[1].secondario.T_sat",
    "portata_vapore_kg_s": "gv[1].secondario.q_s",
    "livello_GV_m": "gv[1].livello",
    "rapporto_circolazione": "gv[1].secondario.rapportoCircolazione",
    "Q_GV_W": "gv[1].Q_secondario",
    "portata_alimento_kg_s": "alimento[1].valvolaAlimento.m_flow",
    "T_alimento_K": "alimento[1].tubiPreriscaldatore.medium[5].T",
    "apertura_ammissione": "linea[1].apertura",
    "p_cassa_Pa": "linea[1].cassa.medium.p",
    "P_AP_W": "linea[1].ap.W",
    "P_BP1_W": "linea[1].bp1.W",
    "P_BP2_W": "linea[1].bp2.W",
    "titolo_scarico": "linea[1].bp2.x_out",
    "p_condensatore_Pa": "linea[1].condensatore.medium.p",
    "portata_bypass_kg_s": "linea[1].m_bypass",
    "P_turbine_W": "P_turbine",
    "Q_mare_W": "Q_mare",
    "W_pompe_W": "W_pompe",
    "P_elettrica_W": "P_elettrica",
    "P_perdite_generatori_W": "P_perdite_gen",
    "P_propulsione_W": "P_propulsione",
    "P_hotel_W": "hotel.P_assorbita",
    "P_ausiliari_W": "ausiliari.P_assorbita",
    "frequenza_Hz": "f",
    "w_asse_rad_s": "asse[1].w",
    "P_asse_W": "P_asse",
    "velocita_nodi": "v_nodi",
    "resistenza_N": "scafo.R",
    "velocita_m_s": "scafo.v",
}
REGIME = ["P_termica_W", "T_media_K", "p_primario_Pa", "p_vapore_Pa", "velocita_nodi"]


def carica(riusa: bool) -> pd.DataFrame:
    csv = ROOT / "build" / f"{MOD}_res.csv"
    if not (riusa and csv.exists()):
        r = subprocess.run([str(ROOT / "scripts" / "run.sh"), MOD], capture_output=True, text=True)
        if r.returncode != 0:
            print(r.stdout[-3000:], r.stderr[-3000:], sep="\n")
            sys.exit("FAIL: simulazione della mappatura non riuscita")
    colonne = {"impianto." + v for v in VARIABILI.values()} | {"time"}
    df = pd.read_csv(csv, usecols=lambda c: c.strip('"') in colonne)
    df.columns = [c.strip('"').replace("impianto.", "") for c in df.columns]
    return df


def main() -> int:
    v = Verifiche()
    df = carica("--riusa" in sys.argv)
    t = df["time"].to_numpy()
    righe = []
    print("Punti di regime")
    for k, (tf, x) in enumerate(zip(T_FINE, X_ASSI)):
        media = (t > tf - 200) & (t <= tf)
        finestra = (t > tf - 300) & (t <= tf)
        riga = {"x_assi": x}
        for nome, var in VARIABILI.items():
            riga[nome] = df[var].to_numpy()[media].mean()
        # derivate
        riga["LF"] = riga["P_termica_W"] / P_NOM
        riga["T_media_C"] = riga["T_media_K"] - 273.15
        riga["margine_saturazione_K"] = T_SAT_PRIMARIO - riga["T_uscita_K"]
        riga["pinch_GV_K"] = riga["T_uscita_GV_primario_K"] - riga["T_sat_vapore_K"]
        riga["eta_ciclo"] = riga["P_turbine_W"] / (2 * riga["Q_GV_W"])
        riga["eta_impianto"] = riga["P_elettrica_W"] / riga["P_termica_W"]
        riga["eta_propulsivo"] = riga["resistenza_N"] * riga["velocita_m_s"] / max(riga["P_asse_W"], 1.0)
        riga["nodi_per_MWt"] = riga["velocita_nodi"] / (riga["P_termica_W"] / 1e6)
        variazioni = {n: np.ptp(df[VARIABILI[n]].to_numpy()[finestra]) / max(abs(riga[n]), 1e-9) for n in REGIME}
        peggiore = max(variazioni, key=variazioni.get)
        print(f"  x = {x:.2f}: LF {100 * riga['LF']:5.1f} %, {riga['velocita_nodi']:5.2f} nodi, "
              f"P_el {riga['P_elettrica_W'] / 1e6:5.2f} MW; variazione massima negli ultimi 300 s: "
              f"{variazioni[peggiore]:.1e} ({peggiore})")
        v.check(f"x = {x:.2f}: a regime", variazioni[peggiore], 1e-3)
        v.check(f"x = {x:.2f}: T media al riferimento del programma [K]", riga["T_media_K"] - riga["T_media_rif_K"], 0.5)
        v.check(f"x = {x:.2f}: bypass chiuso (il reattore segue il carico) [kg/s]", riga["portata_bypass_kg_s"], 0.01)
        v.check(f"x = {x:.2f}: pressione del primario 15.5 MPa [MPa]", (riga["p_primario_Pa"] - 15.5e6) / 1e6, 0.05)
        ingresso = riga["P_termica_W"] + riga["W_pompe_W"]
        uscita = riga["P_turbine_W"] + riga["Q_mare_W"]
        # residuo riferito alla potenza nominale: è di 20-70 kW a tutti i carichi (energia ancora in accumulo e termini
        # fuori bilancio come riscaldatori e perdite del pressurizzatore), quindi pesa di più in relativo a basso carico
        v.check(f"x = {x:.2f}: reattore + pompe = turbine + mare [rel. a P_nom]", (ingresso - uscita) / P_NOM, 1e-3)
        righe.append(riga)

    tab = pd.DataFrame(righe)
    v.check("LF cresce con la velocità degli assi", float(np.any(np.diff(tab["LF"].to_numpy()) >= 0)), 0)
    v.check("velocità della nave cresce con la velocità degli assi", float(np.any(np.diff(tab["velocita_nodi"].to_numpy()) >= 0)), 0)
    tab = tab.sort_values("LF").reset_index(drop=True)
    out = ROOT / "build" / "mappatura_regime.csv"
    tab.to_csv(out, index=False)
    print(f"Tabella scritta: {out.relative_to(ROOT)} ({len(tab)} punti, {len(tab.columns)} colonne)")
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
