within SeaCore.Controls;
block TGSpeedController "Speed governor of a TG: droop on the admission valve plus secondary correction"
  import Modelica.Units.SI;
  parameter SI.AngularVelocity w_rif = 376.99 "Reference speed (60 Hz)";
  parameter Real statismo(unit="1") = 0.04 "Droop";
  parameter Real apertura0(unit="1") = 0.6 "Opening with zero error and zero correction";
  parameter Real escursione(unit="1") = 0.8 "Opening change between no load and full load";
  Modelica.Blocks.Interfaces.RealInput w(unit="rad/s") "TG speed"
    annotation (Placement(transformation(extent={{-120,40},{-100,60}})));
  Modelica.Blocks.Interfaces.RealInput correzione(unit="1") "Secondary frequency correction (common to the TGs)"
    annotation (Placement(transformation(extent={{-120,-60},{-100,-40}})));
  Modelica.Blocks.Interfaces.RealOutput apertura(unit="1") "Opening of the admission valve"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
equation
  apertura = min(1, max(0.02, apertura0 + escursione*(w_rif - w)/(statismo*w_rif) + correzione));
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="TG speed"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,16}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="TG speed"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Turbine governor with droop", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="opening = a0 + b (ω_ref - ω)/(droop ω_ref) + correction", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="limited to [0.02, 1]", horizontalAlignment=TextAlignment.Left)}));
end TGSpeedController;
