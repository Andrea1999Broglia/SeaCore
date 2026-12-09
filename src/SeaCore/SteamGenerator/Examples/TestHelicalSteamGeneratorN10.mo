within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGeneratorN10
  "TestHelicalSteamGenerator with 10 nodes: grid convergence of the finite-volume module against the quasi-static module (G-12)"
  extends TestHelicalSteamGenerator(n=10);
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorN10;
