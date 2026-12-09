within SeaCore.Reactor.Examples;
model TestDecayHeat "Instantaneous shutdown of fission after infinite irradiation: residual power"
  extends Modelica.Icons.Example;

  SeaCore.Reactor.Components.DecayHeat dec;
  Modelica.Blocks.Sources.Step n(height=-1, offset=1, startTime=10);

equation
  connect(n.y, dec.n);

  annotation (experiment(StartTime=0, StopTime=172800, Tolerance=1e-8, Interval=10));
end TestDecayHeat;
