within SeaCore.Controls;
block FrequencyController "Secondary frequency control: integral of the frequency error, common to all TGs"
  import Modelica.Units.SI;
  parameter SI.AngularVelocity w_rif = 376.99 "Reference speed (60 Hz)";
  parameter SI.Time Ti = 30 "Integral time";
  parameter Real k(unit="1") = 20 "Gain on the relative speed error";
  Modelica.Blocks.Interfaces.RealInput w(unit="rad/s") "TG speed (switchboard)"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealOutput correzione(unit="1")
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Real x(start=0, fixed=true) "Integral state";
equation
  der(x) = k*(w_rif - w)/w_rif/Ti;
  correzione = max(-0.5, min(0.5, x));
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="f"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,16}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="f"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Secondary frequency control", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="dx/dt = k (ω_ref - ω)/(ω_ref Ti)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="correction = x, limited to ±0.5", horizontalAlignment=TextAlignment.Left)}));
end FrequencyController;
