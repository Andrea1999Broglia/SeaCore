within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGeneratorQSN40
  "TestHelicalSteamGeneratorQS with 40 wall nodes instead of the 20 of the ship: grid convergence of the quasi-static module (G-12)"
  // Initial wall profile: each of the 20 steady-state values repeated over 2 nodes
  extends TestHelicalSteamGeneratorQS(n=40, gv(T_parete_start_nodi={d.T_parete_regime[div(i + 1, 2)] for i in 1:40}));
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorQSN40;
