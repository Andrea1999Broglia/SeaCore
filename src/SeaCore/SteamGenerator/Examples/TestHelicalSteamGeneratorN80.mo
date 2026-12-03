within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGeneratorN80
  "TestHelicalSteamGenerator with 80 nodes: grid convergence of the finite-volume module against the quasi-static module (G-12)"
  extends TestHelicalSteamGenerator(n=80);
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorN80;
