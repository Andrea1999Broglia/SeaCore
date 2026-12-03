within SeaCore.ThermalHydraulics.Examples;
model TestColumnHeel "Vertical column (in the ship frame) with the ship at rest heeled by 20°: dp = d*g*H*cos(20°)"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave(rollio0=Modelica.Units.Conversions.from_deg(20));

  SeaCore.ThermalHydraulics.Pipe colonna(redeclare package Medium = Medium,
    nNodi=4, r_a={0, 10, 10}, r_b={0, 10, 0}, A=0.01, dp_nom=1e4, m_flow_nom=10, pressioneRelativa=true,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione);

  Modelica.Fluid.Sources.Boundary_pT alto(redeclare package Medium = Medium, nPorts=1, p=15.5e6, T=573.15);
  Modelica.Fluid.Sources.MassFlowSource_T tappo(redeclare package Medium = Medium, nPorts=1, m_flow=0, T=573.15);

equation
  connect(alto.ports[1], colonna.port_a);
  connect(colonna.port_b, tappo.ports[1]);

  annotation (experiment(StartTime=0, StopTime=10, Tolerance=1e-6, Interval=0.1));
end TestColumnHeel;
