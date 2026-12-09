within SeaCore.Electrical.Components;
model InductionMotor "Induction motor on the switchboard: torque proportional to the slip with respect to the switchboard frequency"
  import Modelica.Units.SI;
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid() "Grid data";
  parameter SI.AngularVelocity w_nom "Nominal speed (at nominal torque, nominal frequency)";
  parameter SI.Torque tau_nom "Nominal torque";
  parameter Real s_nom(unit="1") = 0.01 "Nominal slip";
  final parameter SI.AngularVelocity w_sinc_nom = w_nom/(1 - s_nom) "Synchronous speed at nominal frequency";
  final parameter Real k(unit="N.m.s/rad") = tau_nom/(w_sinc_nom - w_nom) "Torque-slip slope";

  Modelica.Electrical.Analog.Interfaces.PositivePin p "Switchboard";
  Modelica.Electrical.Analog.Interfaces.NegativePin n;
  Modelica.Mechanics.Rotational.Interfaces.Flange_b flange "Shaft (towards the pump)";
  Modelica.Blocks.Interfaces.BooleanInput acceso "Breaker closed";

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

  annotation (Documentation(info="<html>
<p>As <code>Primary.Components.SimpleInductionMotor</code>, but connected to the switchboard: the synchronous speed
follows the frequency (here proportional to the equivalent voltage) and the air-gap power tau w_sinc is absorbed from the
switchboard. The rotor losses (tau (w_sinc - w)) are included; iron and stator losses are not.</p>
</html>"));
end InductionMotor;
