within SeaCore.ThermalHydraulics.Examples;
model TestHeatExchanger "Counter-flow water-water exchanger with Dittus-Boelter: steady state and step of the hot flow"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  parameter SI.MassFlowRate m1 = 50 "Flow of the hot side";
  parameter SI.MassFlowRate m2 = 50 "Flow of the cold side";
  parameter SI.Temperature T1_in = 583.15 "Hot inlet (310 °C, 15.5 MPa)";
  parameter SI.Temperature T2_in = 473.15 "Cold inlet (200 °C, 7 MPa)";

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.ThermalHydraulics.HeatExchanger scambiatore(redeclare package Medium1 = Medium,
    redeclare package Medium2 = Medium, nNodi=20, L=10,
    A1=0.02, D_h1=0.015, dp_nom1=1e5, m_flow_nom1=m1, p_start1=15.5e6, T_start1=(T1_in + T2_in)/2,
    A2=0.03, D_h2=0.02, dp_nom2=1e5, m_flow_nom2=m2, p_start2=7e6, T_start2=(T1_in + T2_in)/2,
    s_parete=1.5e-3);

  Modelica.Fluid.Sources.MassFlowSource_T caldo(redeclare package Medium = Medium, nPorts=1, use_m_flow_in=true, T=T1_in);
  Modelica.Fluid.Sources.Boundary_pT uscitaCaldo(redeclare package Medium = Medium, nPorts=1, p=15.5e6, T=T1_in);
  Modelica.Fluid.Sources.MassFlowSource_T freddo(redeclare package Medium = Medium, nPorts=1, m_flow=m2, T=T2_in);
  Modelica.Fluid.Sources.Boundary_pT uscitaFreddo(redeclare package Medium = Medium, nPorts=1, p=7e6, T=T2_in);
  Modelica.Blocks.Sources.Step portataCalda(height=-0.3*m1, offset=m1, startTime=50) "Step of -30 % at 50 s";

  SI.HeatFlowRate Q1 = scambiatore.lato1.m_flow[1]*inStream(scambiatore.port_a1.h_outflow)
    - scambiatore.lato1.m_flow[21]*scambiatore.lato1.medium[20].h "Power given by the hot side (at the ports)";
  SI.HeatFlowRate Q2 = scambiatore.lato2.m_flow[21]*scambiatore.lato2.medium[20].h
    - scambiatore.lato2.m_flow[1]*inStream(scambiatore.port_a2.h_outflow) "Power received by the cold side (at the ports)";

equation
  connect(caldo.ports[1], scambiatore.port_a1);
  connect(scambiatore.port_b1, uscitaCaldo.ports[1]);
  connect(freddo.ports[1], scambiatore.port_a2);
  connect(scambiatore.port_b2, uscitaFreddo.ports[1]);
  connect(portataCalda.y, caldo.m_flow_in);

  annotation (experiment(StartTime=0, StopTime=150, Tolerance=1e-7, Interval=0.1));
end TestHeatExchanger;
