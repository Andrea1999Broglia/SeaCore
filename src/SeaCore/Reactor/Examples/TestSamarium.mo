within SeaCore.Reactor.Examples;
model TestSamarium "Samarium at equilibrium at nominal power, shutdown at 50 h; second core started clean"
  extends Modelica.Icons.Example;

  SeaCore.Reactor.Components.SamariumPromethium sm;
  SeaCore.Reactor.Components.SamariumPromethium smPulito(inizioEquilibrio=false) "Clean core at full power";
  Modelica.Blocks.Sources.Step n(height=-1, offset=1, startTime=180000);
  Modelica.Blocks.Sources.Constant n1(k=1);

equation
  connect(n.y, sm.n);
  connect(n1.y, smPulito.n);

  annotation (experiment(StartTime=0, StopTime=4000000, Tolerance=1e-8, Interval=600));
end TestSamarium;
