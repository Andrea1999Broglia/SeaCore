within SeaCore.ThermalHydraulics.Examples;
model TestColumnStatic "Columns closed at the bottom, ship at rest: dp = d*g*H (vertical) and d*g*H (inclined, same elevation)"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.ThermalHydraulics.Pipe verticale(redeclare package Medium = Medium,
    nNodi=4, r_a={0, 0, 10}, r_b={0, 0, 0}, A=0.01, dp_nom=1e4, m_flow_nom=10, pressioneRelativa=true,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione) "10 m high";
  SeaCore.ThermalHydraulics.Pipe inclinato(redeclare package Medium = Medium,
    nNodi=4, r_a={0, 0, 10}, r_b={10, 0, 0}, A=0.01, dp_nom=1e4, m_flow_nom=10, pressioneRelativa=true,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione) "Inclined at 45°, 10 m difference in elevation";

  Modelica.Fluid.Sources.Boundary_pT alto(redeclare package Medium = Medium, nPorts=2, p=15.5e6, T=573.15);
  Modelica.Fluid.Sources.MassFlowSource_T tappo1(redeclare package Medium = Medium, nPorts=1, m_flow=0, T=573.15);
  Modelica.Fluid.Sources.MassFlowSource_T tappo2(redeclare package Medium = Medium, nPorts=1, m_flow=0, T=573.15);

equation
  connect(alto.ports[1], verticale.port_a);
  connect(alto.ports[2], inclinato.port_a);
  connect(verticale.port_b, tappo1.ports[1]);
  connect(inclinato.port_b, tappo2.ports[1]);

  annotation (experiment(StartTime=0, StopTime=10, Tolerance=1e-6, Interval=0.1));
end TestColumnStatic;
