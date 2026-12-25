within SeaCoreTP.SteamGenerator.Examples;
model TestHelicalSteamGeneratorSCN160 "As TestHelicalSteamGeneratorSC, with 160 nodes: finest grid (dual of SeaCore TestHelicalSteamGeneratorN160)"
  extends TestHelicalSteamGeneratorSC(n=160, gv(
    h_start_tubi={Modelica.Math.Vectors.interpolate(x20, d.h_tubi_regime, min(max((i - 0.5)/160, x20[1]), x20[20]))
      for i in 1:160},
    T_parete_start_nodi={Modelica.Math.Vectors.interpolate(x20, d.T_parete_regime, min(max((i - 0.5)/160, x20[1]),
      x20[20])) for i in 1:160}));
protected
  final parameter Real x20[20] = {(i - 0.5)/20 for i in 1:20} "Positions of the 20-node steady profile (G-07)";
  annotation (experiment(StartTime=0, StopTime=1500, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorSCN160;
