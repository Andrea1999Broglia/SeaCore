within SeaCore.Controls;
block PressureController "Pressurizer pressure: proportional heaters and spray beyond a dead band"
  import Modelica.Units.SI;
  parameter SI.AbsolutePressure p_rif = 15.5e6 "Reference pressure";
  parameter SI.HeatFlowRate Q0 = 50e3 "Heaters with zero error (compensate the losses)";
  parameter SI.HeatFlowRate Q_max = 1.2e6 "Maximum heater power";
  parameter Real k_risc(unit="W/Pa") = 5 "Heaters: +500 kW per 0.1 MPa below the reference";
  parameter SI.PressureDifference banda_spray = 0.1e6 "The spray opens beyond p_rif + band";
  parameter Real k_spray(unit="1/Pa") = 5e-6 "Spray: full opening 0.2 MPa beyond the band";
  Modelica.Blocks.Interfaces.RealInput p(unit="Pa") "Pressurizer pressure"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealOutput Q_riscaldatori(unit="W")
    annotation (Placement(transformation(extent={{100,40},{120,60}})));
  Modelica.Blocks.Interfaces.RealOutput apertura_spray(unit="1")
    annotation (Placement(transformation(extent={{100,-60},{120,-40}})));
equation
  Q_riscaldatori = min(Q_max, max(0, Q0 + k_risc*(p_rif - p)));
  apertura_spray = min(1, max(0, k_spray*(p - p_rif - banda_spray)));
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="PRZ p"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,16}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="PRZ p"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Pressurizer pressure", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="heaters = Q0 + k_h (p_ref - p), limited to [0, Q_max]", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="spray = k_s (p - p_ref - band), limited to [0, 1]", horizontalAlignment=TextAlignment.Left)}));
end PressureController;
