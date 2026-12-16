within SeaCore.Primary.Components;
model Pressurizer "Two-region pressurizer (liquid and vapour, not in equilibrium): heaters, spray, surge"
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

  Medium.BaseProperties liquido(preferredMediumStates=true, p(start=p_start),
    h(start=Medium.bubbleEnthalpy(Medium.setSat_p(p_start)))) "Liquid region";
  Medium.BaseProperties vapore(preferredMediumStates=true, p(start=p_start),
    h(start=Medium.dewEnthalpy(Medium.setSat_p(p_start)))) "Vapour region";
  Medium.SaturationProperties sat = Medium.setSat_p(p) "Saturation at the pressurizer pressure";
  SI.SpecificEnthalpy h_ls = Medium.bubbleEnthalpy(sat) "Saturated liquid enthalpy";
  SI.SpecificEnthalpy h_vs = Medium.dewEnthalpy(sat) "Saturated vapour enthalpy";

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
  SI.SpecificEntropy s_v = Medium.specificEntropy(vapore.state) "Specific entropy of the vapour";
  SI.Mass M_tot = M_l + M_v "Total mass";
  SI.Energy U_tot = U_l + U_v "Total internal energy";

initial equation
  p = p_start;
  livello = livello_start;
  liquido.h = h_ls;
  vapore.h = h_vs;

equation
  assert(livello > 0.05*H and livello < 0.95*H, "Pressurizer level outside the range 5..95 %",
    AssertionLevel.warning);

  liquido.p = p;
  vapore.p = p;
  liquido.Xi = Medium.X_default[1:Medium.nXi];
  vapore.Xi = Medium.X_default[1:Medium.nXi];
  M_l = V_l*liquido.d;
  M_v = V_v*vapore.d;
  U_l = M_l*liquido.u;
  U_v = M_v*vapore.u;

  // Mass exchanges between the regions: relaxation towards saturation
  w_ev = noEvent(max(0, M_l*(liquido.h - h_ls)))/((h_vs - h_ls)*tau_ev);
  w_cond = noEvent(max(0, M_v*(h_vs - vapore.h)))/((h_vs - h_ls)*tau_cond);
  Q_int = noEvent(max(0, M_v*(vapore.h - h_vs)))/tau_sh;

  // Balances (the work -p dV is exchanged between the regions: the total is at constant volume)
  der(M_l) = w_surge + w_cond - w_ev;
  der(M_v) = w_spray + w_ev - w_cond;
  der(U_l) = w_surge*Modelica.Fluid.Utilities.regStep(w_surge, inStream(port_surge.h_outflow), liquido.h, m_flow_small) + w_cond*h_ls - w_ev*h_vs + Q_riscaldatori + Q_int - p*der(V_l);
  der(U_v) = w_spray*Modelica.Fluid.Utilities.regStep(w_spray, inStream(port_spray.h_outflow), vapore.h, m_flow_small) + w_ev*h_vs - w_cond*h_ls - Q_perdite - Q_int + p*der(V_l);

  // Ports: liquid head on the surge port, vapour at the spray
  port_surge.p = p + liquido.d*(SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, r_fondo + {0, 0, livello/2})
    *({0, 0, -livello}));
  port_spray.p = p;
  port_surge.h_outflow = liquido.h;
  port_spray.h_outflow = vapore.h;
  port_surge.Xi_outflow = liquido.Xi;
  port_spray.Xi_outflow = vapore.Xi;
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
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-72}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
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
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Two regions at the same pressure, not in equilibrium", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="dM_l/dt = w_surge + w_cond - w_flash", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="dM_v/dt = w_spray + w_flash - w_cond", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="dU_l/dt, dU_v/dt: one energy balance per region", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="w_flash = M_l (h_l - h_ls)+ / [(h_vs - h_ls) τ_ev]", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-30},{470,-46}}, textColor={0,0,0}, textString="w_cond = M_v (h_vs - h_v)+ / [(h_vs - h_ls) τ_cond]", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-52},{470,-68}}, textColor={0,0,0}, textString="p_surge = p + ρ_l g_eff level", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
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
end Pressurizer;
