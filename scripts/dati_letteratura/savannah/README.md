# NS Savannah — prove in mare del 1962

Fonti: REF-128 (*N.S. Savannah Safety Assessment*, Volume V, Part I, NRC ADAMS ML26236A234) e REF-129 (Part II,
ML26236A235), scaricate il 2026-10-19; testo OCR convertito in `build/fonti/savannah/` (non versionato).

| File | Contenuto | Origine |
|---|---|---|
| (pagina della fonte) | prove di durata a potenza normale e massima (bilancio termico, reattore, vapore) | Part I, Table 1, pp. IV-11/IV-12 |
| (pagina della fonte) | potenza con varie combinazioni di pompe (T media, salto termico, portata e pressione del vapore per anello) | Part II, Table V-B-1 |
| (pagina della fonte) | elenco delle otto prove di transitorio | Part II, Table V-C-1 |
| (pagina della fonte) | 60 % al carico base senza regolazione (barre non mosse) | Part II, Fig. V-C1 |
| (pagina della fonte) | 100 % al carico base con regolazione manuale | Part II, Fig. V-C2 |
| (pagina della fonte) | avanti tutta → indietro tutta in mare | Part II, Fig. V-C3 |
| (pagina della fonte) | coefficienti di reattività misurati in potenza: temperatura 3,0–3,5 ¢/°F, potenza 1,0–1,5 ¢/MW (usati nella variante `LoopPrimarySteamFlowControlSavannah`, V-22) | Part II, Chapter III.D.1, pp. 147–148 |
| `savannah_VC1.csv` | Fig. V-C1 digitalizzata (metodo e incertezze nell'intestazione) | Part II, Fig. V-C1 |

Uso: confronto della risposta naturale dell'impianto a 2 anelli con la prova V-C1: finding V-22, banco `SteamGenerator.Examples.LoopPrimarySteamFlowControl` e varianti,
`scripts/test_savannah.py`, notebook `04_steam_generator` §4.
