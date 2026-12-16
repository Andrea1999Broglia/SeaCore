within SeaCore.Secondary.Components;
model SeawaterCooling "Sea water in the condenser tubes: heat removed with ε-NTU at uniform condensing temperature"
  import Modelica.Units.SI;

  parameter SI.ThermalConductance UA "Global conductance (tubes, fouling, condensation)";
  parameter SI.SpecificHeatCapacity cp = 4000 "Specific heat of sea water";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port "Steam side (condensing temperature)"
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));
  Modelica.Blocks.Interfaces.RealInput m_flow(unit="kg/s") "Sea-water flow"
    annotation (Placement(transformation(extent={{-120,30},{-100,50}})));
  Modelica.Blocks.Interfaces.RealInput T_mare(unit="K") "Sea-water inlet temperature"
    annotation (Placement(transformation(extent={{-120,-50},{-100,-30}})));

  Real NTU(unit="1") = UA/(max(m_flow, 1e-3)*cp);
  SI.HeatFlowRate Q = port.Q_flow "Heat removed";
  SI.Temperature T_uscita = T_mare + Q/(max(m_flow, 1e-3)*cp) "Sea-water outlet temperature";

equation
  port.Q_flow = m_flow*cp*(port.T - T_mare)*(1 - exp(-NTU));

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{0,70},{0,100}}, color={191,0,0}, thickness=1),
      Rectangle(extent={{-100,70},{100,-100}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Line(points={{-90,22},{-75,38},{-60,22},{-45,38},{-30,22},{-15,38},{0,22},{15,38},{30,22},{45,38},{60,22},{75,38},{90,22}}, color={255,255,255}, thickness=1, smooth=Smooth.Bezier),
      Line(points={{-90,-23},{-75,-7},{-60,-23},{-45,-7},{-30,-23},{-15,-7},{0,-23},{15,-7},{30,-23},{45,-7},{60,-23},{75,-7},{90,-23}}, color={255,255,255}, thickness=1, smooth=Smooth.Bezier),
      Line(points={{-90,-68},{-75,-52},{-60,-68},{-45,-52},{-30,-68},{-15,-52},{0,-68},{15,-52},{30,-68},{45,-52},{60,-68},{75,-52},{90,-68}}, color={255,255,255}, thickness=1, smooth=Smooth.Bezier),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,16}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Line(points={{0,70},{0,100}}, color={191,0,0}, thickness=1),
      Rectangle(extent={{-100,70},{100,-100}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Line(points={{-90,22},{-75,38},{-60,22},{-45,38},{-30,22},{-15,38},{0,22},{15,38},{30,22},{45,38},{60,22},{75,38},{90,22}}, color={255,255,255}, thickness=1, smooth=Smooth.Bezier),
      Line(points={{-90,-23},{-75,-7},{-60,-23},{-45,-7},{-30,-23},{-15,-7},{0,-23},{15,-7},{30,-23},{45,-7},{60,-23},{75,-7},{90,-23}}, color={255,255,255}, thickness=1, smooth=Smooth.Bezier),
      Line(points={{-90,-68},{-75,-52},{-60,-68},{-45,-52},{-30,-68},{-15,-52},{0,-68},{15,-52},{30,-68},{45,-52},{60,-68},{75,-52},{90,-68}}, color={255,255,255}, thickness=1, smooth=Smooth.Bezier),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Condenser tubes, effectiveness-NTU", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="Q = m cp (T_cond - T_sea) [1 - exp(-NTU)]", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="NTU = UA/(m cp)", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Q = m cp (T_cond - T_sea)(1 - exp(-UA/(m cp))): heat exchanger with one fluid at uniform temperature (condensation).</p>
</html>"));
end SeawaterCooling;
