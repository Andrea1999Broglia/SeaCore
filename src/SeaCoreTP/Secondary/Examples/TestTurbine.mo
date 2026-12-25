within SeaCoreTP.Secondary.Examples;
model TestTurbine
  "ThermoPower SteamTurbineStodola (unchanged, TP-D-16) on the bench of SeaCore.Secondary.Examples.TestTurbine: back-pressure ramp and admission ramp at fixed ratio"
  extends Modelica.Icons.Example;
  package Medium = ThermoPower.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SI.AbsolutePressure p_nom = 5.4e6 "Nominal admission (downstream of the valves)";
  parameter SI.AbsolutePressure p_out_nom = 0.5e6 "Nominal exhaust";
  parameter SI.MassFlowRate m_nom = 41 "Nominal flow";
  parameter SI.SpecificEnthalpy h_sat = Medium.dewEnthalpy(Medium.setSat_p(p_nom));
  parameter SI.Density d_nom = Medium.dewDensity(Medium.setSat_p(p_nom));
  parameter SI.Area Kt = m_nom/sqrt(p_nom*d_nom*(1 - (p_out_nom/p_nom)^2)) "Stodola constant, as in SeaCore";
  parameter Real eta_nom(unit="1") = SeaCoreTP.Secondary.nominalEfficiency(p_nom, h_sat, p_out_nom, 0.87)
    "SeaCore efficiency at the nominal point (Baumann)";
  inner ThermoPower.System system;

  // Case 1: fixed admission, exhaust from 5.39 to 0.2 MPa
  ThermoPower.Water.SourcePressure ammissione1(redeclare package Medium = Medium, p0=p_nom, h=h_sat);
  ThermoPower.Water.SteamTurbineStodola ap1(redeclare package Medium = Medium, wnom=m_nom, pnom=p_nom, Kt=Kt,
    eta_iso_nom=eta_nom, eta_mech=1, PRstart=p_nom/p_out_nom);
  ThermoPower.Water.SinkPressure scarico1(redeclare package Medium = Medium, p0=p_out_nom, h=2.6e6, use_in_p0=true);
  Modelica.Blocks.Sources.Ramp p_scarico(height=0.2e6 - 5.39e6, offset=5.39e6, duration=10);
  Modelica.Mechanics.Rotational.Sources.ConstantSpeed generatore1(w_fixed=376.99);

  // Case 2: admission from 5.4 to 2.7 MPa, exhaust = 0.1 * admission
  ThermoPower.Water.SourcePressure ammissione2(redeclare package Medium = Medium, p0=p_nom, h=h_sat, use_in_p0=true,
    use_in_h=true);
  ThermoPower.Water.SteamTurbineStodola ap2(redeclare package Medium = Medium, wnom=m_nom, pnom=p_nom, Kt=Kt,
    eta_iso_nom=eta_nom, eta_mech=1, PRstart=10);
  ThermoPower.Water.SinkPressure scarico2(redeclare package Medium = Medium, p0=p_out_nom, h=2.6e6, use_in_p0=true);
  Modelica.Blocks.Sources.Ramp p_ammissione(height=-2.7e6, offset=p_nom, duration=10);
  Modelica.Blocks.Sources.RealExpression h_ammissione(y=Medium.dewEnthalpy(Medium.setSat_p(p_ammissione.y)))
    "Saturated steam at the admission pressure";
  Modelica.Blocks.Math.Gain rapporto(k=0.1);
  Modelica.Mechanics.Rotational.Sources.ConstantSpeed generatore2(w_fixed=376.99);
equation
  connect(ammissione1.flange, ap1.inlet);
  connect(ap1.outlet, scarico1.flange);
  connect(p_scarico.y, scarico1.in_p0);
  connect(ap1.shaft_b, generatore1.flange);
  connect(ammissione2.flange, ap2.inlet);
  connect(ap2.outlet, scarico2.flange);
  connect(p_ammissione.y, ammissione2.in_p0);
  connect(h_ammissione.y, ammissione2.in_h);
  connect(p_ammissione.y, rapporto.u);
  connect(rapporto.y, scarico2.in_p0);
  connect(ap2.shaft_b, generatore2.flange);
  annotation (experiment(StartTime=0, StopTime=10, Tolerance=1e-7, Interval=0.02),
    Documentation(info="<html>
<p>Phase F5 of SeaCoreTP: the ThermoPower <code>SteamTurbineStodola</code>, unchanged (TP-D-16), with the Stodola constant
of the SeaCore turbine, <code>eta_mech = 1</code> (SeaCore has no mechanical loss in the section) and the constant
isentropic efficiency set to the SeaCore efficiency at the nominal point (<code>nominalEfficiency</code>). Same cases as
<code>SeaCore.Secondary.Examples.TestTurbine</code>; <code>scripts/test_tp_secondary.py</code> compares the two.</p>
</html>"));
end TestTurbine;
