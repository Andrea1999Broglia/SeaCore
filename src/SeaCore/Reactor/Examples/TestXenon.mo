within SeaCore.Reactor.Examples;
model TestXenon "Xenon at equilibrium at nominal power, shutdown at 10 h: xenon peak"
  extends Modelica.Icons.Example;

  SeaCore.Reactor.Components.XenonIodine xe;
  Modelica.Blocks.Sources.Step n(height=-1, offset=1, startTime=36000);

equation
  connect(n.y, xe.n);

  annotation (experiment(StartTime=0, StopTime=216000, Tolerance=1e-8, Interval=60));
end TestXenon;
