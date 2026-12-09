# Verifica incrociata con TANDEM

Banchi con gli stessi dati e le stesse condizioni al contorno in due librerie, per la verifica *code-to-code* di
SeaCore contro la libreria TANDEM v1.1 (REF-135, REF-136; reattore E-SMR da 540 MWt). TANDEM non ha dati
sperimentali: è una verifica, non una validazione.

| Banco | `CrossCheckTD` (TANDEM v1.1 + ThermoPower 3.2 di TANDEM, MSL 4.0.0) | `CrossCheckSC` (SeaCore, MSL 4.0.0) |
|---|---|---|
| `Kinetics` | `Core.BaseClasses.NeutronicKinetics`, 6 e 8 gruppi E-SMR | `Reactor.Components.PointKinetics` con gli stessi dati |
| `Xenon` | `NeutronicKinetics` con lo xeno e Doppler algebrico | `PointKinetics` + `XenonIodine` con gli stessi dati |

Le due librerie non si caricano mai insieme: `scripts/test_crosscheck_tandem.py` clona TANDEM in `build/tandem/`
(commit `dc0fae77`, licenza BSD-3 modificata; non si committa), simula ogni lato in una sessione omc separata
(`build/confronto_tandem/td/`, `sc/`) e confronta i CSV. TANDEM è provata dagli autori solo in Dymola: le modifiche
necessarie in omc stanno nei banchi come modificatori (cinetica con `initOpt = fixedState`), mai nei file di TANDEM.
I parametri dei due pacchetti devono restare uguali.
