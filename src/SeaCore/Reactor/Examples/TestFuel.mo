within SeaCore.Reactor.Examples;
model TestFuel "Power step (50% -> 100%) with coolant at fixed temperature; feedback"
  extends Modelica.Icons.Example;
  parameter SeaCore.Reactor.Data.Core dn;
  parameter Modelica.Units.SI.Temperature T_refr = 568.15 "Fixed coolant temperature";

  SeaCore.Reactor.Components.Fuel c1(C=dn.C_comb, UA=dn.UA_comb) "Lumped";
  SeaCore.Reactor.Components.Fuel c3(nNodi=3, C=dn.C_comb, UA=dn.UA_comb,
    forma={0.25, 0.5, 0.25}) "Three axial nodes";
  SeaCore.Reactor.Components.Feedbacks fb;

  Modelica.Blocks.Sources.Step P(height=0.5*dn.P_nom, offset=0.5*dn.P_nom, startTime=1);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature refr1(T=T_refr);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature refr3[3](each T=T_refr);
  Modelica.Blocks.Sources.Constant Tm(k=T_refr + 10);

equation
  connect(P.y, c1.P);
  connect(P.y, c3.P);
  connect(c1.heatPorts[1], refr1.port);
  connect(c3.heatPorts, refr3.port);
  connect(c1.T_media, fb.Tf);
  connect(Tm.y, fb.Tm);

  annotation (experiment(StartTime=0, StopTime=40, Tolerance=1e-8, Interval=0.01));
end TestFuel;
