within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGeneratorQS
  "Bench of the SG module with quasi-static secondary (G1): steady state and feedwater step -10 % at 1200 s (comparison with the finite-volume module)"
  extends TestHelicalSteamGenerator(redeclare model SGModule =
    SeaCore.SteamGenerator.HelicalSteamGeneratorQS, gv(T_parete_start_nodi=d.T_parete_regime));
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorQS;
