within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGeneratorValveQS
  "TestHelicalSteamGeneratorValve with the quasi-static module of the ship (no secondary storage, G-15)"
  extends TestHelicalSteamGeneratorValve(redeclare model SGModule = SeaCore.SteamGenerator.HelicalSteamGeneratorQS,
    gv(T_parete_start_nodi=d.T_parete_regime));
  annotation (experiment(StartTime=0, StopTime=3600, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorValveQS;
