within SeaCore.ThermalHydraulics.Examples;
model TestValve "MSL valves with Kv: feedwater (linear and equal-percentage) and saturated steam up to choking"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  parameter SI.AbsolutePressure p_alim = 7.2e6 "Upstream pressure, feedwater";
  parameter SI.PressureDifference dp_alim = 2e5 "Pressure drop across the water valves";
  parameter SI.Temperature T_alim = 413.15 "Feedwater temperature (140 °C)";
  parameter SI.AbsolutePressure p_vap = 5.5e6 "Upstream pressure, saturated steam";
  parameter Real R = 50 "Rangeability of the equal-percentage characteristic";

  inner Modelica.Fluid.System system;

  // Water: the same opening on two characteristics
  Modelica.Fluid.Sources.Boundary_pT monte(redeclare package Medium = Medium, nPorts=2, p=p_alim, T=T_alim);
  Modelica.Fluid.Valves.ValveIncompressible lineare(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=300, dp_nominal=dp_alim, m_flow_nominal=80);
  Modelica.Fluid.Valves.ValveIncompressible equipercentuale(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=300, dp_nominal=dp_alim, m_flow_nominal=80,
    redeclare function valveCharacteristic =
      Modelica.Fluid.Valves.BaseClasses.ValveCharacteristics.equalPercentage (rangeability=R));
  Modelica.Fluid.Sources.Boundary_pT valle(redeclare package Medium = Medium, nPorts=2, p=p_alim - dp_alim, T=T_alim);
  Modelica.Blocks.Sources.Ramp apertura(height=0.95, offset=0.05, duration=10) "Opening from 0.05 to 1 in 10 s";

  // Steam: full opening, downstream pressure from 5.45 to 1 MPa
  Modelica.Fluid.Sources.Boundary_ph monteVapore(redeclare package Medium = Medium, nPorts=1, p=p_vap,
    h=Medium.dewEnthalpy(Medium.setSat_p(p_vap)));
  Modelica.Fluid.Valves.ValveCompressible vapore(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=100, p_nominal=p_vap, dp_nominal=0.5e6, m_flow_nominal=20,
    Fxt_full=0.5);
  Modelica.Fluid.Sources.Boundary_pT valleVapore(redeclare package Medium = Medium, nPorts=1, use_p_in=true, T=550);
  Modelica.Blocks.Sources.Ramp p_valle(height=1e6 - 5.45e6, offset=5.45e6, duration=10);
  Modelica.Blocks.Sources.Constant aperturaPiena(k=1);

  SI.Density d_alim = Medium.density(Medium.setState_phX(p_alim, monte.ports[1].h_outflow)) "Upstream water density";
  SI.Density d_vap = Medium.density(Medium.setState_phX(p_vap, monteVapore.ports[1].h_outflow)) "Upstream steam density";

equation
  connect(monte.ports[1], lineare.port_a);
  connect(monte.ports[2], equipercentuale.port_a);
  connect(lineare.port_b, valle.ports[1]);
  connect(equipercentuale.port_b, valle.ports[2]);
  connect(apertura.y, lineare.opening);
  connect(apertura.y, equipercentuale.opening);
  connect(monteVapore.ports[1], vapore.port_a);
  connect(vapore.port_b, valleVapore.ports[1]);
  connect(p_valle.y, valleVapore.p_in);
  connect(aperturaPiena.y, vapore.opening);

  annotation (experiment(StartTime=0, StopTime=10, Tolerance=1e-8, Interval=0.02));
end TestValve;
