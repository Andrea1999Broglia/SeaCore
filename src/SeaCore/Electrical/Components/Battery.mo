within SeaCore.Electrical.Components;
model Battery
  "Battery energy storage on the switchboard behind a bidirectional converter: the power command is limited by the converter rating and, near the limits, by the state of charge"
  import Modelica.Units.SI;
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid() "Grid data";
  parameter SI.Power P_max = 30e6 "Converter rating, in charge and in discharge";
  parameter SI.Energy E_nom = 10*3.6e9 "Nominal energy of the cells (10 MWh)";
  parameter Real SOC_start(unit="1") = 0.5 "Initial state of charge";
  parameter Real SOC_min(unit="1") = 0.1 "State of charge below which no discharge is allowed";
  parameter Real SOC_max(unit="1") = 0.9 "State of charge above which no charge is allowed";
  parameter Real dSOC(unit="1") = 0.05 "Band of state of charge over which the power is reduced to zero at the limits";
  parameter Real eta(unit="1") = 0.95 "Efficiency of cells and converter in each direction (round trip eta^2)";

  Modelica.Electrical.Analog.Interfaces.PositivePin p
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));
  Modelica.Electrical.Analog.Interfaces.NegativePin n
    annotation (Placement(transformation(extent={{-10,-110},{10,-90}})));
  Modelica.Blocks.Interfaces.RealInput P_rif(unit="W") "Power requested to the switchboard (positive in discharge)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=180, origin={110,60})));
  Modelica.Blocks.Interfaces.RealOutput P_rete(unit="W") "Power given to the switchboard (positive in discharge)"
    annotation (Placement(transformation(extent={{100,0},{120,20}})));
  Modelica.Blocks.Interfaces.RealOutput SOC(unit="1", start=SOC_start, fixed=true) "State of charge"
    annotation (Placement(transformation(extent={{100,-50},{120,-30}})));

  SI.Voltage v = p.v - n.v;
  SI.Power P_celle "Power taken from the cells (positive in discharge)";
  SI.Energy E = SOC*E_nom "Energy stored in the cells";
protected
  constant SI.Voltage v_small = 100 "Regularisation with the switchboard dead";
equation
  P_rete = min(P_max*min(1, max(0, (SOC - SOC_min)/dSOC)), max(-P_max*min(1, max(0, (SOC_max - SOC)/dSOC)), P_rif));
  P_celle = noEvent(if P_rete > 0 then P_rete/eta else P_rete*eta);
  E_nom*der(SOC) = -P_celle;
  p.i = -P_rete*v/(v^2 + v_small^2);
  p.i + n.i = 0;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{0,60},{0,100}}, color={0,0,255}, thickness=0.5),
      Line(points={{0,-60},{0,-100}}, color={0,0,255}, thickness=0.5),
      Rectangle(extent={{-80,60},{80,-60}}, lineColor={0,0,0}, fillColor={215,240,205}, fillPattern=FillPattern.Solid, radius=10),
      Rectangle(extent={{-60,35},{-35,-35}}, lineColor={0,127,0}, fillColor={0,170,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-25,35},{0,-35}}, lineColor={0,127,0}, fillColor={0,170,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{10,35},{35,-35}}, lineColor={0,127,0}, fillColor={0,170,80}, fillPattern=FillPattern.Solid),
      Line(points={{52,0},{70,0}}, color={0,0,0}, thickness=0.5),
      Line(points={{61,9},{61,-9}}, color={0,0,0}, thickness=0.5),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-6}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Line(points={{0,60},{0,100}}, color={0,0,255}, thickness=0.5),
      Line(points={{0,-60},{0,-100}}, color={0,0,255}, thickness=0.5),
      Rectangle(extent={{-80,60},{80,-60}}, lineColor={0,0,0}, fillColor={215,240,205}, fillPattern=FillPattern.Solid, radius=10),
      Rectangle(extent={{-60,35},{-35,-35}}, lineColor={0,127,0}, fillColor={0,170,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-25,35},{0,-35}}, lineColor={0,127,0}, fillColor={0,170,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{10,35},{35,-35}}, lineColor={0,127,0}, fillColor={0,170,80}, fillPattern=FillPattern.Solid),
      Line(points={{52,0},{70,0}}, color={0,0,0}, thickness=0.5),
      Line(points={{61,9},{61,-9}}, color={0,0,0}, thickness=0.5),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Energy storage with converter", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="P = P_ref, limited by ±P_max and by the SOC range", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="E_nom dSOC/dt = -P/η  (discharge),  -P η  (charge)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="i = P v/(v² + v_small²)", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Quasi-stationary model of a battery energy storage system (cells, bidirectional converter and transformer) on the
equivalent switchboard of <code>Electrical</code>: it injects the active power <code>P_rete</code> as a current
i = -P v/(v<sup>2</sup> + v<sub>small</sub><sup>2</sup>), as <code>PowerLoad</code> with the opposite sign. The
command is clipped to the converter rating and is reduced linearly to zero within <code>dSOC</code> of the limits
of the state of charge; the cells see the losses of each direction (efficiency <code>eta</code>, assumption A-EL-05).
No cell voltage, internal resistance, temperature or ageing: the storage is an energy integrator, adequate for the
transients of a few minutes it is meant for.</p>
</html>"));
end Battery;
