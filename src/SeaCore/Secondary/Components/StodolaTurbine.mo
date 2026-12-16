within SeaCore.Secondary.Components;
model StodolaTurbine "Steam turbine section: Stodola ellipse, isentropic efficiency with Baumann wetness correction"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Medium" annotation (choicesAllMatching=true);

  // Nominal point (defines the Stodola constant)
  parameter SI.MassFlowRate m_flow_nom "Nominal flow";
  parameter SI.AbsolutePressure p_in_nom "Nominal admission pressure";
  parameter SI.AbsolutePressure p_out_nom "Nominal exhaust pressure";
  parameter SI.Density d_in_nom "Nominal admission density";
  parameter Real eta_secco(unit="1") = 0.87 "Isentropic efficiency with dry steam";
  parameter Real a_Baumann(unit="1") = 1 "Baumann coefficient: efficiency loss per unit of mean wetness";
  parameter SI.AngularVelocity w_small = 1 "Regularisation speed of the torque with the shaft at rest";
  final parameter Real K_t(unit="m2") = m_flow_nom/sqrt(p_in_nom*d_in_nom*(1 - (p_out_nom/p_in_nom)^2))
    "Stodola constant";

  Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium, m_flow(start=m_flow_nom)) "Admission"
    annotation (Placement(transformation(extent={{-110,70},{-90,90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium, m_flow(start=-m_flow_nom)) "Exhaust"
    annotation (Placement(transformation(extent={{90,-90},{110,-70}})));
  Modelica.Mechanics.Rotational.Interfaces.Flange_b flange "Shaft (towards the generator)"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));

  SI.MassFlowRate m_flow = port_a.m_flow "Flow";
  SI.AbsolutePressure p_in = port_a.p;
  SI.AbsolutePressure p_out = port_b.p;
  Medium.ThermodynamicState stato_in = Medium.setState_phX(p_in, inStream(port_a.h_outflow), Medium.X_default);
  SI.Density d_in = Medium.density(stato_in);
  SI.SpecificEnthalpy h_in = inStream(port_a.h_outflow);
  SI.SpecificEntropy s_in = Medium.specificEntropy(stato_in);
  SI.SpecificEnthalpy h_is = Medium.isentropicEnthalpy(p_out, stato_in) "Isentropic exhaust enthalpy";
  Real y_in(unit="1") "Wetness at the admission";
  Real y_is(unit="1") "Wetness at the isentropic exhaust";
  Real eta(unit="1") "Effective isentropic efficiency";
  SI.SpecificEnthalpy h_out "Exhaust enthalpy";
  Real x_out(unit="1") "Exhaust quality (1 if superheated)";
  SI.Power W "Mechanical power";
  SI.AngularVelocity w = der(flange.phi) "Shaft speed";

protected
  Medium.SaturationProperties sat_in = Medium.setSat_p(p_in);
  Medium.SaturationProperties sat_out = Medium.setSat_p(p_out);

equation
  // Stodola ellipse (critical flow for p_out -> 0), regularised at zero Δp
  m_flow = K_t*sqrt(d_in/p_in)*Modelica.Fluid.Utilities.regRoot(p_in^2 - p_out^2, 1e-4*p_in_nom^2);

  // Wetness (0 for superheated steam, 1 for liquid)
  y_in = min(1, max(0, (Medium.dewEnthalpy(sat_in) - h_in)/(Medium.dewEnthalpy(sat_in) - Medium.bubbleEnthalpy(sat_in))));
  y_is = min(1, max(0, (Medium.dewEnthalpy(sat_out) - h_is)/(Medium.dewEnthalpy(sat_out) - Medium.bubbleEnthalpy(sat_out))));
  eta = eta_secco*(1 - a_Baumann*(y_in + y_is)/2);
  h_out = h_in - eta*(h_in - h_is);
  x_out = min(1, max(0, (h_out - Medium.bubbleEnthalpy(sat_out))/(Medium.dewEnthalpy(sat_out) - Medium.bubbleEnthalpy(sat_out))));
  W = m_flow*(h_in - h_out);

  // Shaft: the power becomes torque at the speed set by the generator
  flange.tau = -W*w/(w^2 + w_small^2);

  // Ports (reverse flow not foreseen)
  port_a.m_flow + port_b.m_flow = 0;
  port_b.h_outflow = h_out;
  port_a.h_outflow = h_in;
  port_a.Xi_outflow = inStream(port_b.Xi_outflow);
  port_b.Xi_outflow = inStream(port_a.Xi_outflow);
  port_a.C_outflow = inStream(port_b.C_outflow);
  port_b.C_outflow = inStream(port_a.C_outflow);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{60,0},{100,0}}, color={135,135,135}, thickness=3),
      Polygon(points={{-60,30},{60,80},{60,-80},{-60,-30},{-60,30}}, lineColor={0,0,0}, fillColor={192,192,192}, fillPattern=FillPattern.Solid),
      Line(points={{-100,80},{-60,80},{-60,30}}, color={191,0,0}, thickness=1),
      Line(points={{60,-80},{100,-80}}, color={128,128,255}, thickness=1),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-28}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Line(points={{60,0},{100,0}}, color={135,135,135}, thickness=3),
      Polygon(points={{-60,30},{60,80},{60,-80},{-60,-30},{-60,30}}, lineColor={0,0,0}, fillColor={192,192,192}, fillPattern=FillPattern.Solid),
      Line(points={{-100,80},{-60,80},{-60,30}}, color={191,0,0}, thickness=1),
      Line(points={{60,-80},{100,-80}}, color={128,128,255}, thickness=1),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Turbine section", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="m = K √(ρ_in/p_in) √(p_in² - p_out²)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="h_out = h_in - η (h_in - h_is)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="η = η_dry [1 - a (y_in + y_is)/2]     (Baumann)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="W = m (h_in - h_out),   τ = W/ω", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<pre>  m = K_t sqrt(rho_in p_in) sqrt(1 - (p_out/p_in)^2)                      (Stodola ellipse)
  h_out = h_in - eta (h_in - h_is(p_out, s_in)),  eta = eta_secco (1 - a (y_in + y_is)/2)   (Baumann)
  W = m (h_in - h_out),  coppia = W/w</pre>
<p>K_t comes from the nominal point. The mean wetness for the Baumann correction is the mean between admission and isentropic
exhaust (so the relation stays explicit). No mass or energy storage: a volume must be placed between two sections
(crossover pipes). Reverse flow is not foreseen.</p>
</html>"));
end StodolaTurbine;
