within SeaCore.Controls;
block PIAntiWindup
  "PI with back-calculation anti-windup on the command actually applied downstream (limits of the controller and of the actuator, e.g. a rod withdrawal prohibit)"
  import Modelica.Units.SI;
  parameter Real k(unit="1") = 1 "Proportional gain (output per unit of error)";
  parameter SI.Time Ti = 60 "Integral time";
  parameter SI.Time T_t = 5
    "Tracking time constant of the back-calculation (A-CTL-21): the integral follows the applied command within a few T_t";
  parameter Real yMax = 1 "Upper limit of the output";
  parameter Real yMin = 0 "Lower limit of the output";
  parameter Real y_start = 0 "Initial output";
  Modelica.Blocks.Interfaces.RealInput e "Control error (reference - measurement)"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealInput y_applicato
    "Command actually applied downstream (equal to y when nothing limits it: no tracking)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=90, origin={0,-110})));
  Modelica.Blocks.Interfaces.RealOutput y "Limited output"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Real I(start=y_start) "Integral part, in output units";
  Real y_libero "Output before the limits";
initial equation
  I = y_start - k*e;
equation
  y_libero = k*e + I;
  y = min(yMax, max(yMin, y_libero));
  // back-calculation: the integral is pulled towards the applied command when the output is limited here (yMin, yMax)
  // or downstream (y_applicato < y): with y_applicato = y = y_libero the tracking term is exactly zero
  der(I) = k/Ti*e + (y_applicato - y_libero)/T_t;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="PI aw"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,16}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="PI aw"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="PI with back-calculation", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="y = k e + I, limited to [yMin, yMax]", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="dI/dt = k/Ti e + (y_applied - k e - I)/T_t", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>PI controller y = k e + I with the back-calculation anti-windup of &Aring;str&ouml;m and H&auml;gglund:
dI/dt = (k/Ti) e + (y<sub>applied</sub> - y<sub>free</sub>)/T<sub>t</sub>, where y<sub>free</sub> = k e + I is the output
before the limits and y<sub>applied</sub> the command that actually reaches the actuator. When nothing limits the
command (y<sub>applied</sub> = y = y<sub>free</sub>) the block is an ideal PI. When the output saturates at yMin or
yMax, or a downstream logic (the rod withdrawal prohibit) holds the actuator, the integral follows the applied command
with time constant T<sub>t</sub>, so that the controller does not accumulate a demand it cannot execute and does not
release it at full actuator speed when the limit is removed (R-L5-4).</p>
</html>"));
end PIAntiWindup;
