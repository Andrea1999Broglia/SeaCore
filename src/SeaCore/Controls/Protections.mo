within SeaCore.Controls;
block Protections "Plant protections: primary pressure, SG level, turbine trip (latched)"
  import Modelica.Units.SI;
  parameter SI.AbsolutePressure p_min = 13.5e6 "Low primary pressure";
  parameter SI.AbsolutePressure p_max = 17.0e6 "High primary pressure";
  parameter SI.Length livello_min = 0.5 "Low SG level";
  parameter SI.Time ritardo = 0.5 "Actuation delay";
  Modelica.Blocks.Interfaces.RealInput p_prz(unit="Pa")
    annotation (Placement(transformation(extent={{-120,50},{-100,70}})));
  Modelica.Blocks.Interfaces.RealInput livello_gv[2](each unit="m")
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.BooleanInput scatto_turbine "Trip of all turbines"
    annotation (Placement(transformation(extent={{-120,-70},{-100,-50}})));
  Modelica.Blocks.Interfaces.BooleanOutput scram "Scram request (stays active)"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  discrete Integer causa(start=0, fixed=true) "0 none, 1 low p, 2 high p, 3 low SG level, 4 turbine trip";
  discrete SI.Time t_intervento(start=-1, fixed=true);
protected
  Boolean condizione = p_prz < p_min or p_prz > p_max or min(livello_gv) < livello_min or scatto_turbine;
  discrete SI.Time t_inizio(start=-1, fixed=true);
equation
  when condizione then
    t_inizio = time;
  end when;
  when condizione and time >= pre(t_inizio) + ritardo and pre(causa) == 0 then
    causa = if p_prz < p_min then 1 elseif p_prz > p_max then 2 elseif min(livello_gv) < livello_min then 3 else 4;
    t_intervento = time;
  end when;
  scram = causa > 0;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Scram"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-28}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Scram"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Scram signals of the two-loop plant", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="pressurizer pressure out of range", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="low level in a steam generator", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="turbine trip", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="each after a delay", horizontalAlignment=TextAlignment.Left)}));
end Protections;
