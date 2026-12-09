within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGeneratorN40
  "TestHelicalSteamGenerator with 40 nodes: grid convergence of the finite-volume module against the quasi-static module (G-12)"
  extends TestHelicalSteamGenerator(n=40);
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorN40;
