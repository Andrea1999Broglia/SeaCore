within SeaCore.Reactor.Examples;
model TestDoppler "Linear and sqrt(T) Doppler on a fuel temperature ramp from 568 to 1768 K"
  extends Modelica.Icons.Example;

  SeaCore.Reactor.Components.Feedbacks lineare;
  SeaCore.Reactor.Components.Feedbacks radice(dati=SeaCore.Reactor.Data.Feedbacks(dopplerRadice=true));
  Modelica.Blocks.Sources.Ramp Tf(height=1200, duration=100, offset=568.15);
  Modelica.Blocks.Sources.Constant Tm(k=568.15);

equation
  connect(Tf.y, lineare.Tf);
  connect(Tf.y, radice.Tf);
  connect(Tm.y, lineare.Tm);
  connect(Tm.y, radice.Tm);

  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-8, Interval=0.1));
end TestDoppler;
