within SeaCore.Secondary.Examples;
model TestCondenser "Condenser: wet steam at the inlet, condensate extracted at the same flow; sea step of +5 K"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SI.MassFlowRate m = 25 "Steam at the LP turbine exhaust";
  parameter SI.AbsolutePressure p0 = 7e3;
  parameter SI.SpecificEnthalpy h_in = 0.12*Medium.bubbleEnthalpy(Medium.setSat_p(p0))
    + 0.88*Medium.dewEnthalpy(Medium.setSat_p(p0)) "Wet steam with quality 0.88";

  inner Modelica.Fluid.System system;

  SeaCore.Secondary.Components.TwoPhaseTank condensatore(redeclare package Medium = Medium, nPorts=1,
    V=40, A=10, p_start=p0);
  SeaCore.Secondary.Components.SeawaterCooling mare(UA=6.6e6);
  Modelica.Fluid.Sources.MassFlowSource_h scarico(redeclare package Medium = Medium, nPorts=1, m_flow=m, h=h_in);
  Modelica.Fluid.Sources.MassFlowSource_T estrazione(redeclare package Medium = Medium, nPorts=1, m_flow=-m, T=310);
  Modelica.Blocks.Sources.Constant portataMare(k=1950);
  Modelica.Blocks.Sources.Step T_mare(height=5, offset=298.15, startTime=50);

equation
  connect(scarico.ports[1], condensatore.ports[1]);
  connect(condensatore.port_liquido, estrazione.ports[1]);
  connect(condensatore.heatPort, mare.port);
  connect(portataMare.y, mare.m_flow);
  connect(T_mare.y, mare.T_mare);

  annotation (experiment(StartTime=0, StopTime=400, Tolerance=1e-7, Interval=0.1));
end TestCondenser;
