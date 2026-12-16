within SeaCore.Reactor.Components;
model ControlRods "Control rods: rate-limited positioner, S-shaped integral worth curve, scram"
  import Modelica.Constants.pi;

  parameter SeaCore.Reactor.Data.Rods dati = SeaCore.Reactor.Data.Rods() "Parameters";
  parameter Real z_start(unit="1", min=0, max=1) = 0.5 "Initial withdrawal (0 = inserted, 1 = withdrawn)";

  Modelica.Blocks.Interfaces.RealInput z_cmd(unit="1") "Commanded withdrawal (0..1)"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.BooleanInput scram "Scram signal (must stay true: use a latching logic)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=90, origin={0,-110})));
  Modelica.Blocks.Interfaces.RealOutput rho(unit="1")
    "Rod reactivity with respect to all rods inserted (0..W_tot)"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Modelica.Blocks.Interfaces.RealOutput z(unit="1") "Current withdrawal"
    annotation (Placement(transformation(extent={{100,50},{120,70}})));

  Boolean inCaduta "Rods falling on scram (after the release delay)";
  discrete Modelica.Units.SI.Time t_scram(start=0, fixed=true) "Time of the scram signal";

protected
  Real z_state(unit="1", start=z_start, fixed=true) "Withdrawal (state)";

equation
  when scram then
    t_scram = time;
  end when;
  inCaduta = scram and time >= t_scram + dati.ritardo_scram;

  der(z_state) = if inCaduta then (if z_state > 0 then -dati.v_scram else 0)
    else dati.v_max*max(-1, min(1, (max(0, min(1, z_cmd)) - z_state)/dati.banda));
  z = max(0, z_state);
  rho = dati.W_tot*(z - sin(2*pi*z)/(2*pi));

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-52,90},{-38,-20}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-7,90},{7,-20}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{38,90},{52,-20}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-60,20},{60,-85}}, lineColor={0,0,0}, fillColor={255,235,200}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-52,20},{-38,-35}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-7,20},{7,-35}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{38,20},{52,-35}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-6}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-52,90},{-38,-20}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-7,90},{7,-20}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{38,90},{52,-20}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-60,20},{60,-85}}, lineColor={0,0,0}, fillColor={255,235,200}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-52,20},{-38,-35}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-7,20},{7,-35}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{38,20},{52,-35}}, lineColor={0,0,0}, fillColor={90,90,90}, fillPattern=FillPattern.Solid),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Rate-limited rods, S-shaped worth", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="|dz/dt| ≤ v_max towards z_cmd", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="scram: dz/dt = -v_scram after the release delay", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="ρ = W [z - sin(2πz)/(2π)]", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>S-shaped integral curve: rho(z) = W_tot*(z - sin(2*pi*z)/(2*pi)), i.e. differential worth
proportional to sin^2(pi*z) (maximum at mid-stroke, zero at the ends).</p>
<p>Normal motion: speed v_max, proportional to the error within the band.
Scram: <code>ritardo_scram</code> after the edge of the signal, insertion at speed v_scram
down to z = 0.</p>
</html>"));
end ControlRods;
