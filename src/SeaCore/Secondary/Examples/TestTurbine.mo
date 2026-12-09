within SeaCore.Secondary.Examples;
model TestTurbine "HP section with saturated steam: back-pressure ramp (Stodola ellipse) and admission ramp at fixed ratio"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SI.AbsolutePressure p_nom = 5.4e6 "Nominal admission (downstream of the valves)";
  parameter SI.SpecificEnthalpy h_sat = Medium.dewEnthalpy(Medium.setSat_p(p_nom));

  inner Modelica.Fluid.System system;

  // Case 1: fixed admission, exhaust from 5.4 to 0.2 MPa
  Modelica.Fluid.Sources.Boundary_ph ammissione1(redeclare package Medium = Medium, nPorts=1, p=p_nom, h=h_sat);
  SeaCore.Secondary.Components.StodolaTurbine ap1(redeclare package Medium = Medium, m_flow_nom=41,
    p_in_nom=p_nom, p_out_nom=0.5e6, d_in_nom=Medium.dewDensity(Medium.setSat_p(p_nom)));
  Modelica.Fluid.Sources.Boundary_pT scarico1(redeclare package Medium = Medium, nPorts=1, use_p_in=true, T=430);
  Modelica.Blocks.Sources.Ramp p_scarico(height=0.2e6 - 5.39e6, offset=5.39e6, duration=10);
  Modelica.Mechanics.Rotational.Sources.ConstantSpeed generatore1(w_fixed=376.99);

  // Case 2: admission from 5.4 to 2.7 MPa, exhaust = 0.1 * admission
  Modelica.Fluid.Sources.Boundary_ph ammissione2(redeclare package Medium = Medium, nPorts=1, use_p_in=true, use_h_in=true);
  SeaCore.Secondary.Components.StodolaTurbine ap2(redeclare package Medium = Medium, m_flow_nom=41,
    p_in_nom=p_nom, p_out_nom=0.5e6, d_in_nom=Medium.dewDensity(Medium.setSat_p(p_nom)));
  Modelica.Fluid.Sources.Boundary_pT scarico2(redeclare package Medium = Medium, nPorts=1, use_p_in=true, T=430);
  Modelica.Blocks.Sources.Ramp p_ammissione(height=-2.7e6, offset=p_nom, duration=10);
  Modelica.Blocks.Sources.RealExpression h_ammissione(y=Medium.dewEnthalpy(Medium.setSat_p(p_ammissione.y)))
    "Saturated steam at the admission pressure";
  Modelica.Blocks.Math.Gain rapporto(k=0.1);
  Modelica.Mechanics.Rotational.Sources.ConstantSpeed generatore2(w_fixed=376.99);

equation
  connect(ammissione1.ports[1], ap1.port_a);
  connect(ap1.port_b, scarico1.ports[1]);
  connect(p_scarico.y, scarico1.p_in);
  connect(ap1.flange, generatore1.flange);
  connect(ammissione2.ports[1], ap2.port_a);
  connect(ap2.port_b, scarico2.ports[1]);
  connect(p_ammissione.y, ammissione2.p_in);
  connect(h_ammissione.y, ammissione2.h_in);
  connect(p_ammissione.y, rapporto.u);
  connect(rapporto.y, scarico2.p_in);
  connect(ap2.flange, generatore2.flange);

  annotation (experiment(StartTime=0, StopTime=10, Tolerance=1e-7, Interval=0.02));
end TestTurbine;
