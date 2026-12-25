within SeaCoreTP.ThermalHydraulics;
model StaticHead "Algebraic pressure difference between two ThermoPower flanges, no storage (static head in series)"
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialMedium "Medium model";
  ThermoPower.Water.FlangeA flangeA(redeclare package Medium = Medium)
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  ThermoPower.Water.FlangeB flangeB(redeclare package Medium = Medium)
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));
  Modelica.Blocks.Interfaces.RealInput dp(unit="Pa") "Pressure difference flangeA.p - flangeB.p"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={0,60})));
equation
  flangeA.m_flow + flangeB.m_flow = 0;
  flangeA.p - flangeB.p = dp;
  flangeA.h_outflow = inStream(flangeB.h_outflow);
  flangeB.h_outflow = inStream(flangeA.h_outflow);
  flangeA.Xi_outflow = inStream(flangeB.Xi_outflow);
  flangeB.Xi_outflow = inStream(flangeA.Xi_outflow);
  flangeA.C_outflow = inStream(flangeB.C_outflow);
  flangeB.C_outflow = inStream(flangeA.C_outflow);
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,30},{100,-30}}, lineColor={0,0,0}, fillColor={225,238,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-60,22},{60,-22}}, textColor={0,0,0}, textString="ρ g H"),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,16}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,30},{100,-30}}, lineColor={0,0,0}, fillColor={225,238,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-60,22},{60,-22}}, textColor={0,0,0}, textString="ρ g H"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Massless element", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="p_A - p_B = dp", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="flow and enthalpy pass unchanged", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Massless, adiabatic element that imposes <code>dp</code> between its flanges and passes flow and stream variables
unchanged. Used by <code>ShipFlow1DFV</code> to put the static head of the effective gravity in series with a
ThermoPower pipe built with <code>H = 0</code> (TP-D-08).</p>
</html>"));
end StaticHead;
