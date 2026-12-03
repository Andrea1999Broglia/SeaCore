#!/usr/bin/env python3
"""Indice dei parametri dei record Dati in fondo a docs/ASSUMPTIONS.md (appendice tra due marcatori).

Per ogni `parameter` dei file src/SeaCore/*/Data/*.mo (e ogni modificatore di `extends ...(...)` dei record
che ne estendono un altro) scrive record, nome, valore (espressione del codice),
descrizione (commento del codice) e l'ID dell'assunzione che lo copre: quello del record (ASSEGNAZIONE_RECORD) oppure
quello specifico del parametro (ASSEGNAZIONE_PARAMETRO). Esce con errore se un record non ha un'assunzione, se un ID
non esiste in ASSUMPTIONS.md o se i marcatori mancano: un nuovo record Dati va assegnato qui prima di rigenerare.

Uso: python3 scripts/indice_parametri.py
"""
import re
import sys

from sim import ROOT

DOC = ROOT / "docs" / "ASSUMPTIONS.md"
INIZIO, FINE = "<!-- PARAMETRI:inizio -->", "<!-- PARAMETRI:fine -->"

# assunzione di default di ciascun record (percorso relativo a src/SeaCore)
ASSEGNAZIONE_RECORD = {
    "Reactor/Data/Core.mo": "A-COR-02", "Reactor/Data/Feedbacks.mo": "A-NEU-04",
    "Reactor/Data/Rods.mo": "A-NEU-07", "Reactor/Data/Xenon.mo": "A-NEU-06", "Reactor/Data/Samarium.mo": "A-NEU-06",
    "Reactor/Data/Kinetics.mo": "A-NEU-02", "Reactor/Data/Decay.mo": "A-NEU-05",
    "Electrical/Data/Grid.mo": "A-EL-02", "SteamGenerator/Data/UTubeSteamGenerator.mo": "A-SG-05",
    "Primary/Data/LoopPrimary.mo": "A-DP-08", "Propulsion/Data/NavalShip.mo": "A-PRO-01",
    "Secondary/Data/Secondary.mo": "A-SEC-02",
    "SteamGenerator/Data/HelicalSteamGenerator.mo": "A-SG-07",
    "Primary/Data/IntegralPrimary.mo": "A-PRI-06",
    "SteamGenerator/Data/PRHRS.mo": "A-SG-09",
    "Secondary/Data/SecondaryIPWR.mo": "A-SEC-07", "Propulsion/Data/ContainerShip.mo": "A-DP-10",
    "Reactor/Data/U235_1group.mo": "A-NEU-02", "Reactor/Data/U235_6groups.mo": "A-NEU-02",
    "Reactor/Data/ANS73_11groups.mo": "A-NEU-05",
}
# eccezioni per parametro: (record, nome) -> ID
_P = {
    "Reactor/Data/Core.mo": {"P_nom": "A-ARC-01", "p_nom": "A-DP-01", "T_ingresso_nom": "A-DP-01",
                                  "T_uscita_nom": "A-DP-01", "m_flow_nom": "A-DP-02", "dp_nom": "A-DP-03",
                                  "f_moderatore": "A-COR-03", "H_attiva": "A-COR-04", "delta_estrapolazione": "A-COR-04",
                                  "r_ingresso": "A-DP-08", "r_uscita": "A-DP-08", "A_passaggio": "A-DP-08"},
    "Electrical/Data/Grid.mo": {"V_nom": "A-EL-01", "f_nom": "A-EL-01", "w_TG": "A-EL-01", "statismo": "A-CTL-05",
                               "k_EMF": "A-EL-01"},
    "SteamGenerator/Data/HelicalSteamGenerator.mo": {"Q_nom": "A-ARC-09", "p_vapore": "A-ARC-09",
                                                            "T_alimento": "A-DP-04", "m_primario": "A-DP-02",
                                                            "x_dryout": "A-TH-14", "A_primario": "A-SG-08",
                                                            "D_h_primario": "A-SG-08", "dp_primario": "A-SG-08",
                                                            "h_tubi_regime": "A-NUM-09", "T_parete_regime": "A-NUM-09"},
    "SteamGenerator/Data/UTubeSteamGenerator.mo": {"Q_nom": "A-DP-04", "p_nom": "A-DP-04", "m_vapore_nom": "A-DP-04",
                                                  "T_alimento": "A-DP-04", "k_circolazione": "A-SG-03",
                                                  "V_sd0": "A-SG-02", "q_vapore_riser_nom": "A-SG-02", "T_d": "A-SG-01",
                                                  "beta": "A-SG-01", "livello_nom": "A-CTL-03"},
    "Primary/Data/IntegralPrimary.mo": {"p_nom": "A-DP-01", "T_calda": "A-DP-01", "T_fredda": "A-DP-01",
                                           "m_flow_nom": "A-DP-02", "nPompe": "A-PRI-07", "dp_camino": "A-PRI-07",
                                           "dp_aspirazione": "A-PRI-07", "dp_downcomer": "A-PRI-07",
                                           "dp_pompa": "A-PRI-07", "w_pompa": "A-PRI-07", "J_pompa": "A-PRI-07",
                                           "eta_pompa": "A-PRI-07", "s_motore": "A-PRI-07",
                                           "T_secondario": "A-PRI-08", "UA_gv": "A-PRI-08", "nNodi_gv": "A-TH-01",
                                           "V_prz": "A-PRI-09", "A_prz": "A-PRI-09", "r_prz_fondo": "A-PRI-09",
                                           "livello_prz": "A-PRI-09", "Q_perdite_prz": "A-PRI-09",
                                           "A_piastra": "A-PRI-09", "dp_piastra": "A-PRI-09",
                                           "m_flow_surge": "A-PRI-09", "Kv_spray": "A-CTL-02"},
    "Primary/Data/LoopPrimary.mo": {"p_nom": "A-DP-01", "T_calda": "A-DP-01", "T_fredda": "A-DP-01",
                                  "m_flow_anello": "A-DP-02", "dp_gamba_calda": "A-DP-03", "dp_gv": "A-DP-03",
                                  "dp_gamba_fredda": "A-DP-03", "dp_downcomer": "A-DP-03", "dp_pompa": "A-DP-03",
                                  "w_pompa": "A-PRI-02", "J_pompa": "A-PRI-02", "eta_pompa": "A-PRI-02",
                                  "s_motore": "A-PRI-02", "T_secondario": "A-PRI-05", "UA_gv": "A-PRI-05",
                                  "V_prz": "A-PRI-03", "A_prz": "A-PRI-03", "r_prz_fondo": "A-PRI-03",
                                  "livello_prz": "A-PRI-03", "Q_perdite_prz": "A-PRI-03", "Kv_spray": "A-CTL-02",
                                  "nNodi_gv": "A-TH-01"},
    "Propulsion/Data/NavalShip.mo": {"m_nave": "A-DP-07", "L": "A-DP-07", "k_resistenza": "A-DP-07",
                                 "m_aggiunta_rel": "A-PRO-06", "w_scia": "A-PRO-04", "t_deduzione": "A-PRO-04",
                                 "alfaT_inversa": "A-PRO-02", "alfaQ_inversa": "A-PRO-02", "P_motore": "A-PRO-05",
                                 "tau_max_rel": "A-PRO-05", "eta_motore": "A-PRO-05", "J_asse": "A-PRO-07",
                                 "P_asse": "A-DP-07", "w_nom": "A-DP-07", "tau_nom": "A-DP-07", "v_nom": "A-DP-07",
                                 "nAssi": "A-PRO-11", "nMotoriAsse": "A-PRO-11", "P_hotel": "A-DP-06",
                                 "P_resistenza_quadro": "A-EL-04", "f_resistenza_inizio": "A-EL-04",
                                 "f_resistenza_fine": "A-EL-04"},
    "Propulsion/Data/ContainerShip.mo": {"nAssi": "A-PRO-11", "P_motore": "A-PRO-11", "P_hotel": "A-DP-11",
                                         "w_scia": "A-PRO-10", "t_deduzione": "A-PRO-10", "D": "A-PRO-09",
                                         "PD": "A-PRO-09", "EAR": "A-PRO-09", "Z": "A-PRO-09", "w_nom": "A-PRO-09",
                                         "v_nom": "A-PRO-09", "J_asse": "A-PRO-12", "P_resistenza_quadro": "A-EL-04"},
    "Secondary/Data/SecondaryIPWR.mo": {"Kv_bypass": "A-CTL-04"},
    "Secondary/Data/Secondary.mo": {"eta_turbina": "A-SEC-01", "surriscaldamento": "A-SEC-07", "m_vapore": "A-DP-04", "p_vapore": "A-DP-04",
                                      "Kv_bypass": "A-CTL-04", "m_mare": "A-DP-05", "T_mare": "A-DP-05",
                                      "UA_condensatore": "A-DP-05", "alpha_preriscaldatore": "A-SEC-03",
                                      "V_degasatore": "A-SEC-03", "A_degasatore": "A-SEC-03",
                                      "livello_degasatore": "A-SEC-03", "dp_pompa_condensa": "A-SEC-04",
                                      "dp_pompa_alimento": "A-SEC-04"},
}
ASSEGNAZIONE_PARAMETRO = {(r, n): i for r, d in _P.items() for n, i in d.items()}

SCHEMA = re.compile(r"^\s*(?:final\s+)?parameter\s+[\w.]+\s+(\w+)\s*(?:\[[^\]]*\])?\s*(?:\([^)]*\))?\s*(?:=\s*([^\"\n;]+?))?"
                    r"\s*(?:\"([^\"]*)\")?\s*;?\s*$", re.M)


def parametri(testo: str):
    """(nome, valore, descrizione) dei parameter di un record; la descrizione può stare sulla riga seguente."""
    righe = testo.splitlines()
    for k, riga in enumerate(righe):
        m = SCHEMA.match(riga)
        if not m or "parameter" not in riga:
            continue
        nome, valore, descr = m.group(1), (m.group(2) or "").strip(), m.group(3)
        if descr is None and k + 1 < len(righe):
            d = re.match(r'^\s*"([^"]*)"', righe[k + 1])
            descr = d.group(1) if d else ""
        yield nome, valore or "(modifier)", (descr or "").replace("|", "/")
    # modificatori del record esteso: extends Base(nome=valore, ...) (la descrizione è quella del record base)
    m = re.search(r"^\s*extends\s+[\w.]+\s*\(", testo, re.M)
    if m:
        for voce in _voci(testo, m.end()):
            d = re.match(r'^(\w+)\s*=\s*(.*?)\s*(?:"([^"]*)")?\s*$', voce, re.S)
            if d:
                valore = " ".join(d.group(2).split())
                yield d.group(1), valore, (d.group(3) or "modifier of the extended record").replace("|", "/")


def _voci(testo: str, i: int):
    """Voci separate da virgole al primo livello di parentesi da testo[i:] fino alla parentesi che chiude."""
    livello, cur, stringa = 0, "", False
    for c in testo[i:]:
        if c == '"':
            stringa = not stringa
        elif not stringa and c in "({[":
            livello += 1
        elif not stringa and c in ")}]":
            if livello == 0:
                break
            livello -= 1
        if c == "," and livello == 0 and not stringa:
            yield cur.strip(); cur = ""
        else:
            cur += c
    if cur.strip():
        yield cur.strip()


def main() -> int:
    doc = DOC.read_text()
    if INIZIO not in doc or FINE not in doc:
        sys.exit(f"FAIL: marcatori {INIZIO} / {FINE} assenti in {DOC.name}")
    ids = set(re.findall(r"\| (A-[A-Z]+-\d+) \|", doc))
    righe = ["| Record | Parameter | Value (code) | Description (code comment) | Assumption |", "|---|---|---|---|---|"]
    errori = []
    for f in sorted((ROOT / "src" / "SeaCore").glob("*/Data/*.mo")):
        rel = str(f.relative_to(ROOT / "src" / "SeaCore"))
        if f.name == "package.mo":
            continue
        for nome, valore, descr in parametri(f.read_text()):
            a = ASSEGNAZIONE_PARAMETRO.get((rel, nome), ASSEGNAZIONE_RECORD.get(rel))
            if a is None:
                errori.append(f"{rel}: record senza assunzione (aggiungilo ad ASSEGNAZIONE_RECORD)")
                break
            if a not in ids:
                errori.append(f"{rel}.{nome}: {a} non esiste in ASSUMPTIONS.md")
            righe.append(f"| `{rel[:-3].replace('/', '.')}` | `{nome}` | `{valore}` | {descr} | {a} |")
    if errori:
        sys.exit("FAIL:\n" + "\n".join(errori))
    i, j = doc.index(INIZIO) + len(INIZIO), doc.index(FINE)
    DOC.write_text(doc[:i] + "\n" + "\n".join(righe) + "\n" + doc[j:])
    print(f"{len(righe) - 2} parametri scritti in {DOC.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
