within SeaCore.ThermalHydraulics;
model Pump "Centrifugal pump: head and torque curves with the affinity laws, mechanical flange and inertia"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialMedium "Medium (single component)"
    annotation (choicesAllMatching=true);

  // Nominal point
  parameter SI.MassFlowRate m_flow_nom "Nominal flow";
  parameter SI.PressureDifference dp_nom "Nominal head (p_b - p_a)";
  parameter SI.AngularVelocity w_nom "Nominal speed";
  parameter SI.Density d_nom "Nominal fluid density";
  parameter Real eta_nom(unit="1") = 0.85 "Nominal efficiency (hydraulic and mechanical)";
  // Shape of the curves
  parameter Real H0_rel(unit="1", min=1) = 1.25
    "Shut-off head / nominal head, at nominal speed";
  parameter Real C0_rel(unit="1", min=0, max=1) = 0.5
    "Torque at zero flow / nominal torque, at nominal speed";
  // Mechanics
  parameter SI.Inertia J "Inertia of impeller, shaft and flywheel (the motor rotor is separate)";
  parameter SI.MassFlowRate m_flow_small = 1e-3*m_flow_nom
    "Regularisation flow for the heating of the fluid near zero flow";
  parameter Real nu_small(unit="1", min=0) = 0
    "Regularisation of nu|nu| around zero flow (0: none); for parallel pumps with stopped rotors, which otherwise make the Jacobian singular when their flow reverses"
    annotation (Evaluate=true);

  // Initialization
  parameter SeaCore.ThermalHydraulics.Types.Initialization inizializzazione=
    SeaCore.ThermalHydraulics.Types.Initialization.Regime
    "Regime: der(w) = 0; ValoriStart: w = w_start (RegimePressione as Regime)"
    annotation (Evaluate=true);
  parameter SI.AngularVelocity w_start = w_nom "Initial speed" annotation (Dialog(tab="Initialization"));
  parameter SI.MassFlowRate m_flow_start = m_flow_nom "Initial flow" annotation (Dialog(tab="Initialization"));

  final parameter SI.VolumeFlowRate V_flow_nom = m_flow_nom/d_nom "Nominal volume flow";
  final parameter SI.Torque tau_nom = V_flow_nom*dp_nom/(eta_nom*w_nom) "Nominal torque";

  Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium, m_flow(start=m_flow_start))
    "Suction"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium, m_flow(start=-m_flow_start))
    "Discharge"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));
  Modelica.Mechanics.Rotational.Interfaces.Flange_a flange "Shaft (towards the motor)"
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));

  SI.MassFlowRate m_flow = port_a.m_flow "Flow (positive from a to b)";
  SI.Density d "Density at the suction (side a, also in reverse flow)";
  SI.VolumeFlowRate V_flow = m_flow/d "Volume flow";
  SI.PressureDifference dp = port_b.p - port_a.p "Head";
  SI.Angle phi "Shaft angle";
  SI.AngularVelocity w(start=w_start, stateSelect=StateSelect.prefer) "Shaft speed";
  SI.Torque tau_idr "Torque absorbed by the fluid";
  SI.Power W_albero = tau_idr*w "Shaft power given to the fluid";
  SI.Power W_idr = V_flow*dp "Hydraulic power";
  SI.SpecificEnthalpy dh "Enthalpy rise of the fluid (all the shaft power)";
  Real alfa(unit="1") = w/w_nom "Relative speed";
  Real nu(unit="1") = V_flow/V_flow_nom "Relative volume flow";

initial equation
  if inizializzazione == SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart then
    w = w_start;
  else
    der(w) = 0;
  end if;

equation
  d = Medium.density(Medium.setState_phX(port_a.p, inStream(port_a.h_outflow), Medium.X_default));

  // Affinity laws: dp/(d n²) and tau/(d n²) functions of Q/n; here 2nd-degree polynomials
  // nu|nu| regularised as nu sqrt(nu^2 + nu_small^2): with a stopped rotor dp(nu) has zero slope at zero and the
  // sharing between equal pumps in parallel becomes singular when their flow reverses
  dp = dp_nom*d/d_nom*(H0_rel*alfa*abs(alfa) - (H0_rel - 1)*(if nu_small > 0 then nu*sqrt(nu^2 + nu_small^2) else nu*abs(nu)));
  tau_idr = tau_nom*d/d_nom*(C0_rel*alfa*abs(alfa) + (1 - C0_rel)*alfa*nu);

  // Shaft
  phi = flange.phi;
  w = der(phi);
  J*der(w) = flange.tau - tau_idr;

  // Fluid balances: mass without storage; all the shaft power goes into fluid enthalpy
  port_a.m_flow + port_b.m_flow = 0;
  dh = W_albero/sqrt(m_flow^2 + m_flow_small^2);
  port_b.h_outflow = inStream(port_a.h_outflow) + dh;
  port_a.h_outflow = inStream(port_b.h_outflow) + dh;
  port_a.Xi_outflow = inStream(port_b.Xi_outflow);
  port_b.Xi_outflow = inStream(port_a.Xi_outflow);
  port_a.C_outflow = inStream(port_b.C_outflow);
  port_b.C_outflow = inStream(port_a.C_outflow);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,14},{100,-14}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.HorizontalCylinder),
      Rectangle(extent={{-8,100},{8,60}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.VerticalCylinder),
      Ellipse(extent={{-70,70},{70,-70}}, lineColor={0,0,0}, fillColor={235,240,245}, fillPattern=FillPattern.Sphere),
      Polygon(points={{-35,45},{-35,-45},{55,0},{-35,45}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-50}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,14},{100,-14}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.HorizontalCylinder),
      Rectangle(extent={{-8,100},{8,60}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.VerticalCylinder),
      Ellipse(extent={{-70,70},{70,-70}}, lineColor={0,0,0}, fillColor={235,240,245}, fillPattern=FillPattern.Sphere),
      Polygon(points={{-35,45},{-35,-45},{55,0},{-35,45}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.Solid),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Centrifugal pump, affinity laws", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="Δp = Δp_nom ρ/ρ_nom [H0 α|α| - (H0 - 1) ν|ν|]", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="τ = τ_nom ρ/ρ_nom [C0 α|α| + (1 - C0) α ν]", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="J dω/dt = τ_flange - τ", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="Δh = τ ω / m", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-30},{470,-46}}, textColor={0,0,0}, textString="α = ω/ω_nom,   ν = Q/Q_nom", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>With α = w/w_nom and ν = Q/Q_nom (Q volume flow):</p>
<pre>  dp  = dp_nom  * d/d_nom * (H0_rel*α|α| - (H0_rel - 1)*ν|ν|)
  tau = tau_nom * d/d_nom * (C0_rel*α|α| + (1 - C0_rel)*α*ν),     tau_nom = Q_nom*dp_nom/(eta_nom*w_nom)</pre>
<p>The two curves follow the affinity laws (dp and tau scale with α² at constant ν/α) and pass
exactly through the nominal point with efficiency eta_nom. All the shaft power goes into the fluid
as an enthalpy rise (regularised near zero flow with <code>m_flow_small</code>).</p>
<p>With <code>nu_small</code> &gt; 0 the term ν|ν| becomes ν sqrt(ν² + nu_small²): with a stopped rotor the curve dp(ν)
otherwise has zero slope at ν = 0, and with several equal pumps in parallel the sharing of the flow among them
becomes singular when it reverses (integral primary in roll with the pumps stopped). With the default 0 the equation
is the exact one.</p>
<p>The shaft has inertia <code>J</code> and is accessible from the flange <code>flange</code>
(<code>Modelica.Mechanics.Rotational</code>): left free, the pump slows down by itself (coast-down).</p>
<p>Limits: no mass or energy storage; curves valid in the first quadrant and for moderate reverse
flow (they are not the complete four-quadrant homologous curves); no cavitation (NPSH).</p>
</html>"));
end Pump;
