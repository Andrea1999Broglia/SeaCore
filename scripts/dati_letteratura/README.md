# Dati di letteratura usati nei benchmark

Ogni file è un CSV con un'intestazione di commento (`#`) che dice: fonte (ID di `docs/REFERENCES.md`), figura o tabella,
condizioni sperimentali, metodo di estrazione e incertezza. I file si leggono con `pandas.read_csv(f, comment="#")`.
Nessun dato è inventato o ritoccato: i valori sono letti dalle fonti con il metodo indicato.

| File | Fonte | Contenuto | Estrazione | Usato in |
|---|---|---|---|---|
| `siet_attrito_bifase.csv` | REF-41 (Colombo, tesi PoliMi 2013), fig. 2.10–2.12 | gradiente d'attrito adiabatico acqua-vapore nel tubo elicoidale SIET: 68 condizioni (G 200/400/600 kg/m²s, p 3/4/6 MPa, x 0,13–1) con media, minimo e massimo dei marcatori | coordinate vettoriali esatte (`scripts/estrai_dati_siet.py`) | `test_benchmark_siet.py`, nb `ipwr/01`, V-19 |
| `siet_attrito_monofase.csv` | REF-41, fig. 2.9 | fattore d'attrito di Darcy monofase (acqua 20–25 °C), Re 1500–30000, 79 punti | coordinate vettoriali esatte (`scripts/estrai_dati_siet.py`) | `test_benchmark_siet.py`, nb `ipwr/01`, V-19 |
| `siet_dryout.csv` | REF-42 (Santini et al., EPJ WoC 2014), fig. 4 | titolo di primo dryout, 12 prove (G 200–800 kg/m²s, p 11–61 bar) | lettura a vista di una figura raster (±0,01 sul titolo) | `test_benchmark_siet.py`, A-TH-14, V-20 |

Risultati di letteratura citati senza dati (statistiche pubblicate, non ricalcolabili qui):
- REF-43 (Santini et al., IJHMT 2016), Tabella 2: la correlazione di Chen riproduce 1575 coefficienti di scambio in
  ebollizione del tubo SIET (2–6 MPa, 200–800 kg/m²s) con errore medio assoluto 17,6 % e scostamento medio −3,7 %;
  la formulazione dell'annesso elettronico coincide con `Correlazioni.flussoTermicoBifase` salvo il fattore d'elica
  di Jeschke sul termine convettivo (V-20).
- REF-41, Tabella 5.2: Friedel (tubo diritto) sui dati bifase SIET, errore medio relativo 29,1 %; Tabella 3.4: forma
  esplicita di Ito sul monofase turbolento SIET, 3,75 %.

Per aggiungere un insieme di dati: CSV con intestazione completa, voce nella tabella qui sopra, fonte in
`docs/REFERENCES.md` (stato R) e finding.
