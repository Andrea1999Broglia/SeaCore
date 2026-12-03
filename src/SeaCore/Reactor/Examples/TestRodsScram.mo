within SeaCore.Reactor.Examples;
model TestRodsScram "Rods: motion 0.5 -> 0.8 and manual scram; logic: overpower trip on a ramp"
  extends Modelica.Icons.Example;

  // Case 1: positioning and manual scram at t = 200 s
  SeaCore.Reactor.Components.ControlRods barre1;
  SeaCore.Reactor.Components.ScramLogic logica1;
  Modelica.Blocks.Sources.Step z_cmd(height=0.3, offset=0.5, startTime=10);
  Modelica.Blocks.Sources.BooleanStep manuale1(startTime=200);

  // Case 2: power ramp 1 -> 1.3 in 30 s, overpower trip expected at 18 s
  SeaCore.Reactor.Components.ControlRods barre2;
  SeaCore.Reactor.Components.ScramLogic logica2;
  Modelica.Blocks.Sources.Ramp n2(height=0.3, offset=1, duration=30, startTime=0);
  Modelica.Blocks.Sources.Constant z_fermo(k=0.5);
  Modelica.Blocks.Sources.BooleanConstant nessunManuale(k=false);

  // Inputs common to the two cases
  Modelica.Blocks.Sources.Constant n1(k=1);
  Modelica.Blocks.Sources.Constant T_uscita(k=583.15);
  Modelica.Blocks.Sources.Constant portata(k=1);

equation
  connect(z_cmd.y, barre1.z_cmd);
  connect(logica1.scram, barre1.scram);
  connect(n1.y, logica1.n);
  connect(T_uscita.y, logica1.T_uscita);
  connect(portata.y, logica1.portata);
  connect(manuale1.y, logica1.manuale);

  connect(z_fermo.y, barre2.z_cmd);
  connect(logica2.scram, barre2.scram);
  connect(n2.y, logica2.n);
  connect(T_uscita.y, logica2.T_uscita);
  connect(portata.y, logica2.portata);
  connect(nessunManuale.y, logica2.manuale);

  annotation (experiment(StartTime=0, StopTime=210, Tolerance=1e-8, Interval=0.01));
end TestRodsScram;
