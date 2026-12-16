within SeaCore.Reactor.Components;
model ScramLogic "Latching protection logic: overpower, high outlet temperature, low flow, manual"
  import Modelica.Units.SI;

  parameter Real n_max(unit="1") = 1.18 "Overpower threshold (relative power)";
  parameter SI.Temperature T_uscita_max = 603.15 "High outlet temperature threshold (330 °C)";
  parameter Real portata_min(unit="1") = 0.85 "Low flow threshold (relative flow)";
  parameter SI.Time t_abilitazione = 0 "Automatic trips enabled from this time (avoids trips at the start)";

  Modelica.Blocks.Interfaces.RealInput n(unit="1") "Relative fission power"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=90, origin={-60,-110})));
  Modelica.Blocks.Interfaces.RealInput T_uscita(unit="K") "Coolant outlet temperature"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=90, origin={0,-110})));
  Modelica.Blocks.Interfaces.RealInput portata(unit="1") "Relative coolant flow"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=90, origin={60,-110})));
  Modelica.Blocks.Interfaces.BooleanInput manuale "Manual scram"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.BooleanOutput scram "Scram (stays true once activated)"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));

  Boolean trip_potenza = n > n_max;
  Boolean trip_temperatura = T_uscita > T_uscita_max;
  Boolean trip_portata = portata < portata_min;
  Boolean abilitati = time >= t_abilitazione;
  discrete Integer causa(start=0, fixed=true)
    "First cause: 0 none, 1 power, 2 temperature, 3 flow, 4 manual";
  discrete SI.Time t_trip(start=-1, fixed=true) "Time of the scram (-1 if none)";

initial equation
  pre(scram) = false;

equation
  scram = pre(scram) or manuale or (abilitati and (trip_potenza or trip_temperatura or trip_portata));
  when scram then
    t_trip = time;
    causa = if manuale then 4 elseif trip_potenza then 1 elseif trip_temperatura then 2 else 3;
  end when;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Scram"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-28}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Scram"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Latching trip", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="high power:  n > n_max", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="high outlet temperature:  T > T_max", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="low flow:  m/m_nom < minimum", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="or manual", horizontalAlignment=TextAlignment.Left)}));
end ScramLogic;
