within SeaCore.Reactor.Examples;
model TestXenonQuasiStatic "Quasi-static xenon: power ramp from 0.2 to 1, reactivity always at equilibrium"
  extends Modelica.Icons.Example;

  SeaCore.Reactor.Components.XenonIodine xe(quasiStatico=true);
  Modelica.Blocks.Sources.Ramp n(height=0.8, offset=0.2, startTime=10, duration=100);

equation
  connect(n.y, xe.n);

  annotation (experiment(StartTime=0, StopTime=120, Tolerance=1e-8, Interval=0.5));
end TestXenonQuasiStatic;
