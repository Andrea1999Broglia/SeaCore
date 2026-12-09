# Verifica incrociata con ThermoPower

Banchi con le stesse condizioni al contorno in due librerie, per la verifica *code-to-code*:

| Banco | `CrossCheckTP` (ThermoPower 3.1, MSL 3.2.3) | `CrossCheckNS` (SeaCore, MSL 4.0.0) |
|---|---|---|
| `Functions` | `Water.f_chen`, `Water.f_colebrook` | `Correlations.wallHeatFlux` (Chen), `Correlations.darcyFactor` |
| `Turbine` | `Water.SteamTurbineStodola` | `Secondary.Components.StodolaTurbine` (`a_Baumann=0`) |
| `Tube`, `TubeFine` | `Water.Flow1DFV2ph`, 20 e 80 volumi, flusso imposto | `ThermalHydraulics.Pipe`, 20 e 80 volumi, flusso imposto |

Le due librerie non si caricano mai insieme: `scripts/test_crosscheck_thermopower.py` scarica ThermoPower in
`build/thermopower/` (commit `e2b011ac`, licenza Modelica License 2; non si committa), simula ogni lato in una sessione
omc separata (`build/confronto_thermopower/tp/`, `ns/`) e confronta i CSV. Serve la MSL 3.2.3 installata
(`installPackage(Modelica, "3.2.3", exactMatch=true)`). I parametri dei due pacchetti devono restare uguali.

Risultati: finding V-21.
