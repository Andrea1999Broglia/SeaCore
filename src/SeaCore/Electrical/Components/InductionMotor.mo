within SeaCore.Electrical.Components;
model InductionMotor "Induction motor on the switchboard: torque proportional to the slip with respect to the switchboard frequency"
  import Modelica.Units.SI;
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid() "Grid data";
  parameter SI.AngularVelocity w_nom "Nominal speed (at nominal torque, nominal frequency)";
  parameter SI.Torque tau_nom "Nominal torque";
  parameter Real s_nom(unit="1") = 0.01 "Nominal slip";
  final parameter SI.AngularVelocity w_sinc_nom = w_nom/(1 - s_nom) "Synchronous speed at nominal frequency";
  final parameter Real k(unit="N.m.s/rad") = tau_nom/(w_sinc_nom - w_nom) "Torque-slip slope";

  Modelica.Electrical.Analog.Interfaces.PositivePin p "Switchboard"
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));
  Modelica.Electrical.Analog.Interfaces.NegativePin n
    annotation (Placement(transformation(extent={{-10,-110},{10,-90}})));
  Modelica.Mechanics.Rotational.Interfaces.Flange_b flange "Shaft (towards the pump)"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));
  Modelica.Blocks.Interfaces.BooleanInput acceso "Breaker closed"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));

  SI.Voltage v = p.v - n.v "Switchboard voltage";
  SI.AngularVelocity w_sinc = w_sinc_nom*v/dr.V_nom "Synchronous speed (proportional to the frequency)";
  SI.AngularVelocity w = der(flange.phi) "Speed";
  SI.Torque tau "Driving torque";
  SI.Power P_el = tau*w_sinc "Absorbed power (at the air gap; efficiency = 1 - slip)";

equation
  tau = if acceso then k*(w_sinc - w) else 0;
  flange.tau = -tau;
  p.i = P_el*v/(v^2 + 100^2);
  p.i + n.i = 0;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{80,0},{100,0}}, color={135,135,135}, thickness=3),
      Line(points={{0,80},{0,100}}, color={0,0,255}, thickness=0.5),
      Line(points={{0,-80},{0,-100}}, color={0,0,255}, thickness=0.5),
      Ellipse(extent={{-80,80},{80,-80}}, lineColor={0,0,0}, fillColor={255,255,220}, fillPattern=FillPattern.Solid),
      Text(extent={{-60,45},{60,-45}}, textColor={0,0,0}, textString="M", textStyle={TextStyle.Bold})}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-6}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Line(points={{80,0},{100,0}}, color={135,135,135}, thickness=3),
      Line(points={{0,80},{0,100}}, color={0,0,255}, thickness=0.5),
      Line(points={{0,-80},{0,-100}}, color={0,0,255}, thickness=0.5),
      Ellipse(extent={{-80,80},{80,-80}}, lineColor={0,0,0}, fillColor={255,255,220}, fillPattern=FillPattern.Solid),
      Text(extent={{-60,45},{60,-45}}, textColor={0,0,0}, textString="M", textStyle={TextStyle.Bold}),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Induction motor on the switchboard", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="τ = k (ω_sync - ω) if on, otherwise 0", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="ω_sync = ω_sync,nom v/V_nom", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="P_el = τ ω_sync", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>As <code>Primary.Components.SimpleInductionMotor</code>, but connected to the switchboard: the synchronous speed
follows the frequency (here proportional to the equivalent voltage) and the air-gap power tau w_sinc is absorbed from the
switchboard. The rotor losses (tau (w_sinc - w)) are included; iron and stator losses are not.</p>
</html>"));
end InductionMotor;
