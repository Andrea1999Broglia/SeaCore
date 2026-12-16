within SeaCore.SteamGenerator.Components;
model SecondarySide "Recirculating secondary side (Åström-Bell): riser, dome, downcomer, level; Thom boiling on the tubes"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Two-phase medium" annotation (choicesAllMatching=true);

  outer SeaCore.Environment.ShipMotion nave;

  parameter SeaCore.SteamGenerator.Data.UTubeSteamGenerator d = SeaCore.SteamGenerator.Data.UTubeSteamGenerator()
    "SG data";
  parameter Integer n = 10 "Number of heat ports (nodes of the tube wall)";
  parameter SI.Position r[3] = {0, 3.5, 3} "Centre of the tube bundle in the ship frame (for the gravity of the recirculation)";
  parameter SI.CoefficientOfHeatTransfer h_conv = 1000
    "Linear heat transfer term (natural convection), which makes the heat transfer smooth near T_wall = T_sat";

  // Initialization
  parameter Boolean regimeIniziale = true
    "true: zero derivatives with level = livello_start; false: p, quality, level and steam below the surface at the start values"
    annotation (Evaluate=true);
  parameter Medium.AbsolutePressure p_start = d.p_nom "Initial pressure" annotation (Dialog(tab="Initialization"));
  parameter SI.Length livello_start = d.livello_nom "Initial level" annotation (Dialog(tab="Initialization"));
  parameter Real x_start(unit="1") = 0.25 "Initial riser outlet quality" annotation (Dialog(tab="Initialization"));

  final parameter SI.Volume V_t = d.V_riser + d.V_downcomer + d.V_duomo "Total volume of the secondary side";
  final parameter SI.Area A_i = d.A_esterna/n "Outer area of the tubes per heat port";

  Modelica.Fluid.Interfaces.FluidPort_a port_alimento(redeclare package Medium = Medium) "Feedwater"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_vapore(redeclare package Medium = Medium) "Saturated steam (outlet of the dryers)"
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts[n] "Outer face of the tube wall"
    annotation (Placement(transformation(extent={{-10,-110},{10,-90}})));

  // States
  SI.AbsolutePressure p(start=p_start, stateSelect=StateSelect.prefer) "Steam pressure";
  SI.Volume V_wt(stateSelect=StateSelect.prefer) "Total water volume";
  Real x(unit="1", start=x_start, stateSelect=StateSelect.prefer) "Mass quality at the riser outlet";
  SI.Volume V_sd(start=1, stateSelect=StateSelect.prefer) "Steam below the free surface of the dome";

  // Saturation properties and their derivatives with respect to p
  Medium.SaturationProperties sat = Medium.setSat_p(p);
  SI.Temperature T_sat = sat.Tsat;
  SI.Density rho_w = Medium.bubbleDensity(sat);
  SI.Density rho_s = Medium.dewDensity(sat);
  SI.SpecificEnthalpy h_w = Medium.bubbleEnthalpy(sat);
  SI.SpecificEnthalpy h_s = Medium.dewEnthalpy(sat);
  SI.SpecificEnthalpy h_c = h_s - h_w "Latent heat";
  Real drw(unit="kg/(m3.Pa)") = Medium.dBubbleDensity_dPressure(sat);
  Real drs(unit="kg/(m3.Pa)") = Medium.dDewDensity_dPressure(sat);
  Real dhw(unit="J/(kg.Pa)") = Medium.dBubbleEnthalpy_dPressure(sat);
  Real dhs(unit="J/(kg.Pa)") = Medium.dDewEnthalpy_dPressure(sat);
  Real dTs(unit="K/Pa") = Medium.saturationTemperature_derp(p);

  // Riser, downcomer, dome
  Real alfa_v(unit="1") "Mean void fraction in the riser";
  Real dalfa_dx(unit="1") "Derivative of alfa_v with respect to x";
  Real dalfa_dp(unit="1/Pa") "Derivative of alfa_v with respect to p (central differences on rho_w and rho_s)";
  Real dalfa(unit="1/s") "Time derivative of alfa_v";
  Real dM_r(unit="kg/s") "Time derivative of the mass in the riser";
  SI.MassFlowRate q_dc "Downcomer flow (recirculation)";
  SI.MassFlowRate q_r "Flow at the riser outlet";
  SI.Volume V_st = V_t - V_wt "Total steam volume";
  SI.Volume V_wd = V_wt - d.V_downcomer - (1 - alfa_v)*d.V_riser "Water in the dome";
  SI.Length livello = (V_wd + V_sd)/d.A_duomo "Level in the dome (water and bubbles below the free surface)";
  SI.Volume V_sd0_eff = d.V_sd0*max(x*q_dc, 0)/d.q_vapore_riser_nom
    "Åström-Bell V_sd0 proportional to the steam produced in the riser (constant in the original model): at zero
     power no bubbles remain below the free surface";
  Real phi_cond(unit="1") = noEvent(if h_f < h_w then max(V_sd, 0)/(max(V_sd, 0) + 0.05) else 1)
    "The condensation due to the subcooled feedwater vanishes when the steam below the free surface is exhausted";
  SI.Acceleration g_asse "Effective gravity along the SG axis (ship z)";

  // Balances at the ports
  SI.MassFlowRate q_f = port_alimento.m_flow "Feedwater flow";
  SI.MassFlowRate q_s = -port_vapore.m_flow "Steam flow";
  SI.SpecificEnthalpy h_f = inStream(port_alimento.h_outflow) "Feedwater enthalpy";
  SI.HeatFlowRate Q_i[n] "Heat from the wall to the secondary, per port";
  SI.HeatFlowRate Q = sum(Q_i) "Total heat received";
  Real rapportoCircolazione(unit="1") = q_dc/max(q_s, 1e-3) "Circulation ratio";

  // Diagnostics for the conservation tests
  SI.Mass M_tot = rho_s*V_st + rho_w*V_wt "Total mass";
  SI.Energy E_tot = rho_s*h_s*V_st + rho_w*h_w*V_wt - p*V_t + d.C_metallo*T_sat "Total internal energy (metal included)";

protected
  constant SI.PressureDifference dP = 100 "Step of the central differences for dalfa_dp";

initial equation
  if regimeIniziale then
    der(p) = 0;
    der(x) = 0;
    der(V_sd) = 0;
    livello = livello_start;
  else
    p = p_start;
    x = x_start;
    V_sd = 1;
    livello = livello_start;
  end if;

equation
  assert(V_sd > 0, "Negative steam volume below the free surface: revise V_sd0", AssertionLevel.warning);
  // Thom nucleate boiling on the outer face of the tubes: ΔT_sat = 0.022 q''^0.5 exp(-p/8.7 MPa)
  for i in 1:n loop
    Q_i[i] = A_i*(h_conv*(heatPorts[i].T - T_sat) + (heatPorts[i].T - T_sat)*abs(heatPorts[i].T - T_sat)
      /(0.022*exp(-p/8.7e6))^2);
    heatPorts[i].Q_flow = Q_i[i];
  end for;

  // Mean void fraction in the riser and its derivatives
  (alfa_v, dalfa_dx) = SeaCore.SteamGenerator.Components.meanVoidFraction(rho_w, rho_s, x);
  dalfa_dp = (SeaCore.SteamGenerator.Components.meanVoidFraction(rho_w + drw*dP, rho_s + drs*dP, x)
    - SeaCore.SteamGenerator.Components.meanVoidFraction(rho_w - drw*dP, rho_s - drs*dP, x))/(2*dP);
  dalfa = dalfa_dp*der(p) + dalfa_dx*der(x);
  dM_r = d.V_riser*((alfa_v*drs + (1 - alfa_v)*drw)*der(p) + (rho_s - rho_w)*dalfa);
  q_r = q_dc - dM_r;

  // Recirculation (quasi-static momentum): riser head = friction of the recirculation circuit
  g_asse = -SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, r)*{0, 0, 1};
  q_dc = sqrt(2*rho_w*d.A_downcomer*(rho_w - rho_s)*g_asse*max(alfa_v, 0)*d.V_riser/d.k_circolazione);

  // Global mass balance
  (rho_w - rho_s)*der(V_wt) + (V_st*drs + V_wt*drw)*der(p) = q_f - q_s;
  // Global energy balance (shell metal at saturation)
  (rho_w*h_w - rho_s*h_s)*der(V_wt) + (V_st*(h_s*drs + rho_s*dhs) + V_wt*(h_w*drw + rho_w*dhw) - V_t
    + d.C_metallo*dTs)*der(p) = Q + q_f*h_f - q_s*h_s;
  // Riser: combined mass and energy (Åström-Bell)
  d.V_riser*((alfa_v*(h_s*drs + rho_s*dhs) + (1 - alfa_v)*(h_w*drw + rho_w*dhw) - 1)*der(p)
    + (rho_s*h_s - rho_w*h_w)*dalfa) - (h_w + x*h_c)*dM_r = Q - x*h_c*q_dc;
  // Steam below the free surface of the dome (Åström-Bell)
  rho_s*der(V_sd) + V_sd*drs*der(p) + (rho_s*V_sd*dhs + rho_w*V_wd*dhw - V_sd - V_wd)*der(p)/h_c
    + x*(1 + d.beta)*dM_r = rho_s/d.T_d*(V_sd0_eff - V_sd) + (h_f - h_w)/h_c*q_f*phi_cond;

  // Ports
  port_alimento.p = p;
  port_vapore.p = p;
  port_vapore.h_outflow = h_s;
  port_alimento.h_outflow = h_w;
  port_vapore.Xi_outflow = Medium.X_default[1:Medium.nXi];
  port_alimento.Xi_outflow = Medium.X_default[1:Medium.nXi];
  port_vapore.C_outflow = fill(0, Medium.nC);
  port_alimento.C_outflow = fill(0, Medium.nC);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{0,-100},{0,100}}, color={0,127,255}, thickness=1),
      Rectangle(extent={{-90,80},{90,-80}}, lineColor={0,0,0}, fillColor={170,213,255}, fillPattern=FillPattern.Solid, radius=40),
      Rectangle(extent={{-89,-5},{89,-45}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-89,-5},{89,-79}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid, radius=38),
      Rectangle(extent={{-90,80},{90,-80}}, lineColor={0,0,0}, radius=40),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-72}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Line(points={{0,-100},{0,100}}, color={0,127,255}, thickness=1),
      Rectangle(extent={{-90,80},{90,-80}}, lineColor={0,0,0}, fillColor={170,213,255}, fillPattern=FillPattern.Solid, radius=40),
      Rectangle(extent={{-89,-5},{89,-45}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-89,-5},{89,-79}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid, radius=38),
      Rectangle(extent={{-90,80},{90,-80}}, lineColor={0,0,0}, radius=40),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Lumped recirculating boiler (Åström-Bell)", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="states: p, water volume, riser quality x, steam in the dome", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="global mass:  q_feed - q_steam", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="global energy:  Q + q_feed h_feed - q_steam h_s", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="recirculation from the riser void fraction and g_eff", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-30},{470,-46}}, textColor={0,0,0}, textString="boiling: Thom correlation plus a linear term", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-52},{470,-68}}, textColor={0,0,0}, textString="level of the water and bubbles in the dome", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Model of Åström and Bell (<i>Drum-boiler dynamics</i>, Automatica 36, 2000) applied to the secondary side of a
recirculating U-tube SG. States: pressure p, total water volume V_wt, riser outlet quality x, steam volume
below the free surface of the dome V_sd. Liquid and steam are saturated; the riser has a quality linear along the height.</p>
<ul>
<li>global mass and energy balances (shell metal at saturation);</li>
<li>riser: combined mass and energy, which give the dynamics of the quality x;</li>
<li>dome: steam below the free surface with residence time T_d (this is what produces <i>shrink &amp; swell</i>);</li>
<li>quasi-static recirculation: k q_dc^2/2 = rho_w A_dc (rho_w - rho_s) g alfa_v V_r, with g along the SG axis
from the effective gravity of the ship;</li>
<li>heat transfer with the tubes: Thom nucleate boiling, ΔT_sat = 0.022 q''^0.5 exp(-p/8.7 MPa) (SI), plus a small
linear term for smoothness near ΔT = 0.</li>
</ul>
<p>The derivatives of the saturation properties are the explicit ones of the MSL; the derivative of the mean void
fraction with respect to p is computed by central differences, so the model does not require symbolic derivatives of the IF97 functions.</p>
</html>"));
end SecondarySide;
