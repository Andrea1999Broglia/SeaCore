within SeaCore.Controls;
block EmergencyLogic "After a scram: turbine trip, propulsion stop, essential loads, diesel start"
  import Modelica.Units.SI;
  parameter SI.Time ritardo_scatto = 1 "Delay of the turbine trip after the scram";
  parameter SI.Frequency f_min = 58 "Below this frequency the diesel starts also without a scram";
  Modelica.Blocks.Interfaces.BooleanInput scram
    annotation (Placement(transformation(extent={{-120,40},{-100,60}})));
  Modelica.Blocks.Interfaces.RealInput f(unit="Hz") "Switchboard frequency"
    annotation (Placement(transformation(extent={{-120,-60},{-100,-40}})));
  Modelica.Blocks.Interfaces.BooleanOutput scatto_turbine "Emergency stop valves closed, TG breakers open"
    annotation (Placement(transformation(extent={{100,50},{120,70}})));
  Modelica.Blocks.Interfaces.BooleanOutput emergenza "Loads reduced to the essential ones, propulsion stopped"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Modelica.Blocks.Interfaces.BooleanOutput avvio_diesel
    annotation (Placement(transformation(extent={{100,-70},{120,-50}})));
  discrete SI.Time t_scram(start=1e9, fixed=true);
  discrete Boolean bassa_frequenza(start=false, fixed=true);
equation
  when scram then
    t_scram = time;
  end when;
  when f < f_min then
    bassa_frequenza = true;
  end when;
  scatto_turbine = time >= t_scram + ritardo_scatto;
  emergenza = scatto_turbine or bassa_frequenza;
  avvio_diesel = emergenza;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Logic"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-6}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Logic"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Emergency sequence", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="turbine trip = scram + delay", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="emergency = turbine trip or low frequency", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="diesel start = emergency", horizontalAlignment=TextAlignment.Left)}));
end EmergencyLogic;
