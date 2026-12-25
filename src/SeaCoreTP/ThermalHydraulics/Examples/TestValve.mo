within SeaCoreTP.ThermalHydraulics.Examples;
model TestValve "ThermoPower valves with Kv: feedwater (linear and equal-percentage) and saturated steam up to choking (dual of SeaCore.ThermalHydraulics.Examples.TestValve)"
  extends Modelica.Icons.Example;
  import Modelica.Units.SI;
  package Medium = ThermoPower.Water.StandardWater;
  parameter SI.AbsolutePressure p_alim = 7.2e6 "Upstream pressure, feedwater";
  parameter SI.PressureDifference dp_alim = 2e5 "Pressure drop across the water valves";
  parameter SI.Temperature T_alim = 413.15 "Feedwater temperature (140 degC)";
  parameter SI.AbsolutePressure p_vap = 5.5e6 "Upstream pressure, saturated steam";
  parameter Real R = 50 "Rangeability of the equal-percentage characteristic";
  final parameter SI.SpecificEnthalpy h_alim = Medium.specificEnthalpy_pTX(p_alim, T_alim, Medium.X_default);
  final parameter SI.SpecificEnthalpy h_vap = Medium.dewEnthalpy(Medium.setSat_p(p_vap));
  inner ThermoPower.System system;
  // Water: the same opening on two characteristics
  ThermoPower.Water.SourcePressure monte1(p0=p_alim, h=h_alim);
  ThermoPower.Water.SourcePressure monte2(p0=p_alim, h=h_alim);
  ThermoPower.Water.ValveLiq lineare(CvData=ThermoPower.Choices.Valve.CvTypes.Kv, Kv=300, pnom=p_alim,
    dpnom=dp_alim, wnom=80, rhonom=930);
  ThermoPower.Water.ValveLiq equipercentuale(CvData=ThermoPower.Choices.Valve.CvTypes.Kv, Kv=300, pnom=p_alim,
    dpnom=dp_alim, wnom=80, rhonom=930,
    redeclare function FlowChar = ThermoPower.Functions.ValveCharacteristics.equalPercentage (rangeability=R));
  ThermoPower.Water.SinkPressure valle1(p0=p_alim - dp_alim, h=h_alim);
  ThermoPower.Water.SinkPressure valle2(p0=p_alim - dp_alim, h=h_alim);
  Modelica.Blocks.Sources.Ramp apertura(height=0.95, offset=0.05, duration=10) "Opening from 0.05 to 1 in 10 s";
  // Steam: full opening, downstream pressure from 5.45 to 1 MPa
  ThermoPower.Water.SourcePressure monteVapore(p0=p_vap, h=h_vap);
  ThermoPower.Water.ValveVap vapore(CvData=ThermoPower.Choices.Valve.CvTypes.Kv, Kv=100, pnom=p_vap, dpnom=0.5e6,
    wnom=20, rhonom=28, Fxt_full=0.5);
  ThermoPower.Water.SinkPressure valleVapore(use_in_p0=true, h=h_vap);
  Modelica.Blocks.Sources.Ramp p_valle(height=1e6 - 5.45e6, offset=5.45e6, duration=10);
  Modelica.Blocks.Sources.Constant aperturaPiena(k=1);
  SI.Density d_alim = lineare.rho "Upstream water density";
  SI.Density d_vap = vapore.rho "Upstream steam density";
  SI.PressureDifference dp_vapore = vapore.dp;
equation
  connect(monte1.flange, lineare.inlet);
  connect(monte2.flange, equipercentuale.inlet);
  connect(lineare.outlet, valle1.flange);
  connect(equipercentuale.outlet, valle2.flange);
  connect(apertura.y, lineare.theta);
  connect(apertura.y, equipercentuale.theta);
  connect(monteVapore.flange, vapore.inlet);
  connect(vapore.outlet, valleVapore.flange);
  connect(p_valle.y, valleVapore.in_p0);
  connect(aperturaPiena.y, vapore.theta);
  annotation (experiment(StartTime=0, StopTime=10, Tolerance=1e-8, Interval=0.01));
end TestValve;
