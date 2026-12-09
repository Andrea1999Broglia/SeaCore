within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGeneratorN160
  "TestHelicalSteamGenerator with 160 nodes: finest grid of the finite-volume module (G-12)"
  extends TestHelicalSteamGenerator(n=160);
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorN160;
