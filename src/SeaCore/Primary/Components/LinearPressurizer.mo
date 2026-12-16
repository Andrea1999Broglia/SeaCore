within SeaCore.Primary.Components;
model LinearPressurizer
  "Two-region pressurizer (non-equilibrium) with properties linearised around p_start: no two-phase IF97 and no phase events (Z1b)"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Two-phase medium"
    annotation (choicesAllMatching=true);

  outer SeaCore.Environment.ShipMotion nave;

  // Geometry (vertical cylinder)
  parameter SI.Volume V = 8 "Internal volume";
  parameter SI.Area A = 2 "Horizontal cross section";
  final parameter SI.Length H = V/A "Internal height";
  parameter SI.Position r_fondo[3] = {0, 0, 0} "Position of the bottom (surge port) in the ship frame";

  // Exchanges between the regions and with the outside
  parameter SI.Time tau_ev = 1 "Time constant of the evaporation (flashing) of superheated liquid";
  parameter SI.Time tau_cond = 1 "Time constant of the condensation (rainout) of subcooled vapour";
  parameter SI.Time tau_sh = 5
    "Time constant with which superheated vapour (compression) gives its superheat to the liquid (assumption)";
  parameter SI.HeatFlowRate Q_perdite = 0 "Heat losses to the environment (from the vapour region)";
  parameter SI.MassFlowRate m_flow_small = 0.02
    "Flow below which the enthalpy of surge and spray is blended between inflow and outflow (no events)";

  // Initialization: saturated regions
  parameter Medium.AbsolutePressure p_start = 15.5e6 "Initial pressure" annotation (Dialog(tab="Initialization"));
  parameter SI.Length livello_start = H/2 "Initial liquid level" annotation (Dialog(tab="Initialization"));

  Modelica.Fluid.Interfaces.FluidPort_a port_surge(redeclare package Medium = Medium) "Surge line (bottom)"
    annotation (Placement(transformation(extent={{-10,-110},{10,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_a port_spray(redeclare package Medium = Medium) "Spray (top, inflow only)"
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));
  Modelica.Blocks.Interfaces.RealInput Q_riscaldatori(unit="W") "Heater power (in the liquid region)"
    annotation (Placement(transformation(extent={{-120,-70},{-100,-50}})));

  // Properties linearised around p_start, computed once with IF97 (parameters): saturation linear in p, density
  // of each region linear in p and h around its own saturation point (liquid side and vapour side)
  final parameter Medium.SaturationProperties sat0 = Medium.setSat_p(p_start);
  final parameter SI.SpecificEnthalpy h_ls0 = Medium.bubbleEnthalpy(sat0);
  final parameter SI.SpecificEnthalpy h_vs0 = Medium.dewEnthalpy(sat0);
  final parameter Real dhls_dp(unit="J/(kg.Pa)") = Medium.dBubbleEnthalpy_dPressure(sat0);
  final parameter Real dhvs_dp(unit="J/(kg.Pa)") = Medium.dDewEnthalpy_dPressure(sat0);
  final parameter Medium.ThermodynamicState stl0 = Medium.setState_phX(p_start, h_ls0 - 1e3, Medium.X_default)
    "Slightly subcooled liquid (liquid side of saturation)";
  final parameter Medium.ThermodynamicState stv0 = Medium.setState_phX(p_start, h_vs0 + 1e3, Medium.X_default)
    "Slightly superheated vapour (vapour side of saturation)";
  final parameter SI.Density d_l0 = Medium.bubbleDensity(sat0);
  final parameter SI.Density d_v0 = Medium.dewDensity(sat0);
  final parameter Real ddl_dp(unit="kg/(m3.Pa)") = Medium.density_derp_h(stl0);
  final parameter Real ddl_dh(unit="kg2/(m3.J)") = Medium.density_derh_p(stl0);
  final parameter Real ddv_dp(unit="kg/(m3.Pa)") = Medium.density_derp_h(stv0);
  final parameter Real ddv_dh(unit="kg2/(m3.J)") = Medium.density_derh_p(stv0);

  SI.SpecificEnthalpy h_l(start=h_ls0, stateSelect=StateSelect.prefer) "Liquid enthalpy";
  SI.SpecificEnthalpy h_v(start=h_vs0, stateSelect=StateSelect.prefer) "Vapour enthalpy";
  SI.SpecificEnthalpy h_ls = h_ls0 + dhls_dp*(p - p_start) "Saturated liquid enthalpy (linear)";
  SI.SpecificEnthalpy h_vs = h_vs0 + dhvs_dp*(p - p_start) "Saturated vapour enthalpy (linear)";
  SI.Density d_l = d_l0 + ddl_dp*(p - p_start) + ddl_dh*(h_l - h_ls0) "Liquid density (linear)";
  SI.Density d_v = d_v0 + ddv_dp*(p - p_start) + ddv_dh*(h_v - h_vs0) "Vapour density (linear)";

  SI.AbsolutePressure p(start=p_start) "Pressure (equal in the two regions)";
  SI.Volume V_l(start=A*livello_start, stateSelect=StateSelect.prefer) "Liquid volume";
  SI.Volume V_v = V - V_l "Vapour volume";
  SI.Length livello = V_l/A "Liquid level from the bottom";
  SI.Mass M_l "Liquid mass";
  SI.Mass M_v "Vapour mass";
  SI.Energy U_l "Internal energy of the liquid";
  SI.Energy U_v "Internal energy of the vapour";
  SI.MassFlowRate w_surge = port_surge.m_flow "Surge flow (positive inflowing: insurge)";
  SI.MassFlowRate w_spray = port_spray.m_flow "Spray flow";
  SI.MassFlowRate w_ev "Evaporation from the liquid (flashing)";
  SI.MassFlowRate w_cond "Condensation from the vapour (rainout)";
  SI.HeatFlowRate Q_int "Heat from the superheated vapour to the liquid through the interface";
  SI.Mass M_tot = M_l + M_v "Total mass";
  SI.Energy U_tot = U_l + U_v "Total internal energy";

initial equation
  p = p_start;
  livello = livello_start;
  h_l = h_ls;
  h_v = h_vs;

equation
  assert(livello > 0.05*H and livello < 0.95*H, "Pressurizer level outside the range 5..95 %",
    AssertionLevel.warning);
  assert(p > 12e6 and p < 18.5e6, "Linearised pressurizer outside its validity range (about 13-17 MPa)",
    AssertionLevel.warning);
  M_l = V_l*d_l;
  M_v = V_v*d_v;
  U_l = M_l*h_l - p*V_l;
  U_v = M_v*h_v - p*V_v;

  // Mass exchanges between the regions: relaxation towards saturation
  w_ev = noEvent(max(0, M_l*(h_l - h_ls)))/((h_vs - h_ls)*tau_ev);
  w_cond = noEvent(max(0, M_v*(h_vs - h_v)))/((h_vs - h_ls)*tau_cond);
  Q_int = noEvent(max(0, M_v*(h_v - h_vs)))/tau_sh;

  // Balances (the work -p dV is exchanged between the regions: the total is at constant volume)
  der(M_l) = w_surge + w_cond - w_ev;
  der(M_v) = w_spray + w_ev - w_cond;
  der(U_l) = w_surge*Modelica.Fluid.Utilities.regStep(w_surge, inStream(port_surge.h_outflow), h_l, m_flow_small) + w_cond*h_ls - w_ev*h_vs + Q_riscaldatori + Q_int - p*der(V_l);
  der(U_v) = w_spray*Modelica.Fluid.Utilities.regStep(w_spray, inStream(port_spray.h_outflow), h_v, m_flow_small) + w_ev*h_vs - w_cond*h_ls - Q_perdite - Q_int + p*der(V_l);

  // Ports: liquid head on the surge port, vapour at the spray
  port_surge.p = p + d_l*(SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, r_fondo + {0, 0, livello/2})
    *({0, 0, -livello}));
  port_spray.p = p;
  port_surge.h_outflow = h_l;
  port_spray.h_outflow = h_v;
  port_surge.Xi_outflow = Medium.X_default[1:Medium.nXi];
  port_spray.Xi_outflow = Medium.X_default[1:Medium.nXi];
  port_surge.C_outflow = fill(0, Medium.nC);
  port_spray.C_outflow = fill(0, Medium.nC);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-50,98},{50,-98}}, lineColor={0,0,0}, fillColor={170,213,255}, fillPattern=FillPattern.Solid, radius=50),
      Rectangle(extent={{-49,0},{49,-60}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-49,-20},{49,-97}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid, radius=48),
      Line(points={{-20,-88},{-20,-40}}, color={191,0,0}, thickness=1),
      Line(points={{0,-88},{0,-40}}, color={191,0,0}, thickness=1),
      Line(points={{20,-88},{20,-40}}, color={191,0,0}, thickness=1),
      Line(points={{0,88},{-25,55}}, color={0,127,255}, thickness=0.5),
      Line(points={{0,88},{0,55}}, color={0,127,255}, thickness=0.5),
      Line(points={{0,88},{25,55}}, color={0,127,255}, thickness=0.5),
      Rectangle(extent={{-50,98},{50,-98}}, lineColor={0,0,0}, radius=50),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-6}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-50,98},{50,-98}}, lineColor={0,0,0}, fillColor={170,213,255}, fillPattern=FillPattern.Solid, radius=50),
      Rectangle(extent={{-49,0},{49,-60}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-49,-20},{49,-97}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid, radius=48),
      Line(points={{-20,-88},{-20,-40}}, color={191,0,0}, thickness=1),
      Line(points={{0,-88},{0,-40}}, color={191,0,0}, thickness=1),
      Line(points={{20,-88},{20,-40}}, color={191,0,0}, thickness=1),
      Line(points={{0,88},{-25,55}}, color={0,127,255}, thickness=0.5),
      Line(points={{0,88},{0,55}}, color={0,127,255}, thickness=0.5),
      Line(points={{0,88},{25,55}}, color={0,127,255}, thickness=0.5),
      Rectangle(extent={{-50,98},{50,-98}}, lineColor={0,0,0}, radius=50),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Two regions, water properties linearised at p_start", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="same balances as Pressurizer", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="ρ, h_ls, h_vs linear in p - p_start and h - h_sat", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="valid about 13-17 MPa", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p><b>Linearised version</b> (simplification Z1b of the iPWR, decision of 2026-10-01): same equations as the
two-region <code>Pressurizer</code>, but densities and saturation enthalpies linear around <code>p_start</code>
(IF97 derivatives computed once): no IF97 calls during the simulation and no phase-change events.
Validity about 13-17 MPa (range of the protections, 13.5-17 MPa).</p>
<p>Two regions at the same pressure p, each with dynamic mass and energy balances:
the <b>liquid</b> at the bottom (surge, heaters) and the <b>vapour</b> at the top (spray, losses).
The regions can leave saturation: the subcooled liquid of an insurge stays in the liquid and
compresses the vapour (the pressure rises), the spray cools the vapour and condenses it (the pressure falls).
The compressed vapour superheats and gives its superheat to the liquid with time constant <code>tau_sh</code>:
it is the parameter that most determines the pressure rise on an insurge (between the adiabatic limit, tau_sh infinite,
and that of always saturated vapour, tau_sh zero).</p>
<pre>  w_ev   = M_l * max(0, h_l - h_ls) / ((h_vs - h_ls) * tau_ev)     superheated liquid -> vapour
  w_cond = M_v * max(0, h_vs - h_v) / ((h_vs - h_ls) * tau_cond)   subcooled vapour -> liquid
  Q_int  = M_v * max(0, h_v - h_vs) / tau_sh                        vapour superheat -> liquid
  dM_l/dt = w_surge + w_cond - w_ev     dU_l/dt = w_surge h_surge + w_cond h_ls - w_ev h_vs + Q_risc + Q_int - p dV_l/dt
  dM_v/dt = w_spray + w_ev - w_cond     dU_v/dt = w_spray h_spray + w_ev h_vs - w_cond h_ls - Q_perdite - Q_int + p dV_l/dt
  V_l + V_v = V</pre>
<p>The surge port sees the liquid head (effective gravity of the ship, level measured along ship z).
Initialization: start pressure and level, saturated regions.</p>
<p>Limits: no wall condensation and no interfacial heat transfer besides the two relaxations;
free surface always perpendicular to ship z (roll changes only the head, not the shape of the free surface).</p>
</html>"));
end LinearPressurizer;
