within SeaCore.Propulsion.Components;
model PropulsionMotor "Electric propulsion motor with converter: speed control, torque and power limits"
  import Modelica.Units.SI;
  parameter SeaCore.Propulsion.Data.Ship dn = SeaCore.Propulsion.Data.ContainerShip() "Ship data";
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid() "Grid data";
  parameter Real Kp(unit="N.m.s/rad") = 10*dn.J_asse/dn.nMotoriAsse
    "Proportional gain of the speed controller (speed loop of about 10 rad/s on the shaft line)";
  parameter SI.Time Ti = 2 "Integral time of the speed controller";
  parameter Boolean regimeIniziale = true "true: integrator at steady state (speed = reference)" annotation (Evaluate=true);
  parameter SI.Power P_rigenerazione_max = 0
    "Maximum power returned to the switchboard when braking (the rest goes into the braking resistor of the converter)";
  parameter Boolean use_tau_rif = false
    "true: torque follower (motors in tandem): torque request from the master motor on the same shaft, no speed controller"
    annotation (Evaluate=true);
  parameter Boolean use_limite = false "true: relative power limit from the connector limite (power management)"
    annotation (Evaluate=true);
  final parameter SI.Torque tau_max = dn.tau_max_rel*dn.tau_nom "Maximum torque";

  Modelica.Electrical.Analog.Interfaces.PositivePin p "Switchboard"
    annotation (Placement(transformation(extent={{-110,40},{-90,60}})));
  Modelica.Electrical.Analog.Interfaces.NegativePin n
    annotation (Placement(transformation(extent={{-110,-60},{-90,-40}})));
  Modelica.Mechanics.Rotational.Interfaces.Flange_b asse "Shaft (towards the propeller)"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));
  Modelica.Blocks.Interfaces.RealInput w_rif(unit="rad/s") "Requested speed (negative: astern)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={-60,110})));
  Modelica.Blocks.Interfaces.RealInput limite(unit="1") if use_limite "Fraction of the maximum power allowed (0..1)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={0,110})));
  Modelica.Blocks.Interfaces.RealInput tau_rif(unit="N.m") if use_tau_rif "Torque request of the master motor"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={40,110})));
  Modelica.Blocks.Interfaces.RealOutput tau_richiesta(unit="N.m") = tau_u
    "Torque request before the limit (to a follower motor on the same shaft)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=90, origin={80,110})));

  SI.AngularVelocity w = der(asse.phi) "Shaft speed";
  SI.Torque tau "Driving torque";
  Real alimentazione(unit="1") = min(1, max(0, (v/dr.V_nom - 0.5)/0.4))
    "Availability of the switchboard: no torque below 50 % of the voltage (blackout)";
  SI.Torque tau_lim = alimentazione*min(tau_max, limite_int*dn.P_motore/max(abs(w), 0.05*dn.w_nom))
    "Torque limit (torque, power, power management, supply)";
  SI.Torque tau_u "Controller output before the limit";
  Real xi(unit="rad/s", start=0) "Integral state of the controller";
  SI.Power P_meccanica = tau*w "Mechanical power delivered";
  SI.Power P_el "Electrical power absorbed from the switchboard (negative in regenerative braking)";
  SI.Power P_resistenza "Power dissipated in the braking resistor";
  SI.Voltage v = p.v - n.v;

protected
  Modelica.Blocks.Interfaces.RealInput limite_int(unit="1");
  Modelica.Blocks.Interfaces.RealInput tau_rif_int(unit="N.m");

initial equation
  if not use_tau_rif then
    if regimeIniziale then
      der(xi) = 0;
    else
      xi = 0;
    end if;
  end if;

equation
  connect(limite, limite_int);
  if not use_limite then
    limite_int = 1;
  end if;
  connect(tau_rif, tau_rif_int);
  if use_tau_rif then
    tau_u = tau_rif_int;
    xi = 0;
  else
    tau_rif_int = 0;
    tau_u = Kp*(w_rif - w + xi);
    // Back-calculation anti-windup (continuous, without events: the torque limit varies with frequency and voltage)
    der(xi) = (w_rif - w)/Ti + (tau - tau_u)/(Kp*Ti/2);
  end if;
  tau = noEvent(max(-tau_lim, min(tau_lim, tau_u)));
  asse.tau = -tau;
  P_el = if P_meccanica >= 0 then P_meccanica/dn.eta_motore else max(-P_rigenerazione_max, P_meccanica*dn.eta_motore);
  P_resistenza = if P_meccanica >= 0 then 0 else -P_meccanica*dn.eta_motore + P_el;
  p.i = P_el*v/(v^2 + 100^2);
  p.i + n.i = 0;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,75},{-40,-75}}, lineColor={0,0,0}, fillColor={230,230,250}, fillPattern=FillPattern.Solid),
      Line(points={{-100,-75},{-40,75}}, color={0,0,0}, thickness=0.5),
      Line(points={{80,0},{100,0}}, color={135,135,135}, thickness=3),
      Ellipse(extent={{-40,60},{80,-60}}, lineColor={0,0,0}, fillColor={0,128,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-15,35},{55,-35}}, textColor={255,255,255}, textString="M", textStyle={TextStyle.Bold}),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-28}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,75},{-40,-75}}, lineColor={0,0,0}, fillColor={230,230,250}, fillPattern=FillPattern.Solid),
      Line(points={{-100,-75},{-40,75}}, color={0,0,0}, thickness=0.5),
      Line(points={{80,0},{100,0}}, color={135,135,135}, thickness=3),
      Ellipse(extent={{-40,60},{80,-60}}, lineColor={0,0,0}, fillColor={0,128,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-15,35},{55,-35}}, textColor={255,255,255}, textString="M", textStyle={TextStyle.Bold}),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Speed-controlled motor with converter", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="τ_u = Kp (ω_ref - ω + ξ)     or the torque of the master", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="τ = τ_u limited to ±τ_lim", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="τ_lim: maximum torque, power limit, supply voltage", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="P_el = τ ω/η   (motoring)", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Direct-drive motor fed by a frequency converter: PI speed controller with back-calculation
anti-windup (constant Ti/2),
torque limited by tau_max and by P_motore/|w|. With two motors in tandem on one shaft (ContainerShip) the second
motor is a torque follower (use_tau_rif): it receives the request tau_richiesta of the first and applies its own limits,
so the two share the load equally without two integrators fighting on the same shaft (which would leave the split
undetermined at the steady-state initialization). The gain Kp scales with the shaft-line inertia per motor. Overall efficiency eta_motore in both directions (in regenerative
braking the power returns to the switchboard up to P_rigenerazione_max, the rest is dissipated in the braking
resistor: the steam TGs cannot absorb power and the frequency would rise). The rotor inertia is included in that of the shaft line.</p>
</html>"));
end PropulsionMotor;
