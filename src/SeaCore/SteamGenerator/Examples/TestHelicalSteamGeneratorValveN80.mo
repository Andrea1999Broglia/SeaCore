within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGeneratorValveN80
  "TestHelicalSteamGeneratorValve with 80 finite-volume nodes (reference with secondary storage, G-15)"
  extends TestHelicalSteamGeneratorValve(n=80);
  annotation (experiment(StartTime=0, StopTime=3600, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorValveN80;
