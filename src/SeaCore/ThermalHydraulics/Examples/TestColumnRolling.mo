within SeaCore.ThermalHydraulics.Examples;
model TestColumnRolling "Closed off-axis column with roll, pitch and heave: dp(t) = d*gEff(r_mid)·(r_b - r_a)"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave(
    rollio_amp=Modelica.Units.Conversions.from_deg(20), rollio_T=10,
    beccheggio_amp=Modelica.Units.Conversions.from_deg(5), beccheggio_T=7,
    sussulto_amp=1, sussulto_T=8);

  SeaCore.ThermalHydraulics.Pipe colonna(redeclare package Medium = Medium,
    nNodi=4, r_a={5, 10, 10}, r_b={5, 10, 0}, A=0.01, dp_nom=1e4, m_flow_nom=10, m_flow_small=1,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione);

  Modelica.Fluid.Sources.Boundary_pT alto(redeclare package Medium = Medium, nPorts=1, p=15.5e6, T=573.15);
  Modelica.Fluid.Sources.MassFlowSource_T tappo(redeclare package Medium = Medium, nPorts=1, m_flow=0, T=573.15);

equation
  connect(alto.ports[1], colonna.port_a);
  connect(colonna.port_b, tappo.ports[1]);

  annotation (experiment(StartTime=0, StopTime=30, Tolerance=1e-6, Interval=0.05));
end TestColumnRolling;
