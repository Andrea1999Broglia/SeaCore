within SeaCore.Primary.Components;
model SimpleInductionMotor "Simplified induction motor: torque proportional to the slip, on or off"
  import Modelica.Units.SI;

  parameter SI.AngularVelocity w_nom "Nominal speed (at nominal torque)";
  parameter SI.Torque tau_nom "Nominal torque";
  parameter Real s_nom(unit="1") = 0.01 "Nominal slip";
  final parameter SI.AngularVelocity w_sinc = w_nom/(1 - s_nom) "Synchronous speed";
  final parameter Real k(unit="N.m.s/rad") = tau_nom/(w_sinc - w_nom) "Torque-slip slope";

  Modelica.Blocks.Interfaces.BooleanInput acceso "true: motor supplied"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Mechanics.Rotational.Interfaces.Flange_b flange "Shaft (towards the pump)"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));

  SI.AngularVelocity w = der(flange.phi) "Speed";
  SI.Torque tau "Driving torque";
  SI.Power P_el = tau*w_sinc "Electrical power absorbed (air-gap power; iron losses neglected)";

equation
  tau = if acceso then k*(w_sinc - w) else 0;
  flange.tau = -tau;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-70,60},{70,-60}}, lineColor={0,0,0}, fillColor={0,128,255}, fillPattern=FillPattern.HorizontalCylinder),
      Rectangle(extent={{70,10},{100,-10}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.HorizontalCylinder),
      Text(extent={{-50,35},{50,-35}}, textColor={255,255,255}, textString="M", textStyle={TextStyle.Bold}),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-28}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-70,60},{70,-60}}, lineColor={0,0,0}, fillColor={0,128,255}, fillPattern=FillPattern.HorizontalCylinder),
      Rectangle(extent={{70,10},{100,-10}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.HorizontalCylinder),
      Text(extent={{-50,35},{50,-35}}, textColor={255,255,255}, textString="M", textStyle={TextStyle.Bold}),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Linear torque-speed curve near synchronism", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="τ = k (ω_sync - ω) if on, otherwise 0", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="ω_sync = ω_nom/(1 - s_nom)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="k = τ_nom/(ω_sync - ω_nom)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="P_el = τ ω_sync", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Linear part of the torque-speed characteristic of an induction motor near synchronism:
tau = k (w_sinc - w), with k such that at w_nom the torque is tau_nom. Switched off, the torque is zero
(the pump slows down with its inertia only: coast-down). No inertia of its own: it must be added to that of the pump.</p>
<p>Simplified model used by the primary pumps; the ship grid does not model their electrical dynamics.</p>
</html>"));
end SimpleInductionMotor;
