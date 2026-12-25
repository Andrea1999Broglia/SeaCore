within SeaCoreTP.SteamGenerator.Examples;
model TestHelicalSteamGeneratorValveN80 "TestHelicalSteamGeneratorValve with 80 nodes (dual of SeaCore TestHelicalSteamGeneratorValveN80, G-15)"
  extends TestHelicalSteamGeneratorValve(n=80, gv(
    h_start_tubi={Modelica.Math.Vectors.interpolate(x20, d.h_tubi_regime, min(max((i - 0.5)/80, x20[1]), x20[20]))
      for i in 1:80},
    T_parete_start_nodi={Modelica.Math.Vectors.interpolate(x20, d.T_parete_regime, min(max((i - 0.5)/80, x20[1]),
      x20[20])) for i in 1:80}));
protected
  final parameter Real x20[20] = {(i - 0.5)/20 for i in 1:20} "Positions of the 20-node steady profile (G-07)";
  annotation (experiment(StartTime=0, StopTime=3600, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorValveN80;
