within SeaCore.Propulsion.Components;
model Hull "Ship advance: mass (with added mass) and resistance R = k v|v|"
  import Modelica.Units.SI;
  parameter SeaCore.Propulsion.Data.Ship dn = SeaCore.Propulsion.Data.ContainerShip() "Ship data";
  parameter SI.Velocity v_start = 0 "Initial speed";

  Modelica.Mechanics.Translational.Interfaces.Flange_a flange "Thrust bearing"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Mechanics.Translational.Components.Mass massa(m=dn.m_nave*(1 + dn.m_aggiunta_rel), v(start=v_start, fixed=true),
    s(start=0, fixed=true))
    annotation (Placement(transformation(extent={{-50,-18},{0,18}})));
  SI.Velocity v = massa.v "Speed";
  Real v_nodi(unit="1") = v/0.514444 "Speed in knots";
  SI.Position s = massa.s "Distance travelled";
  SI.Force R = dn.k_resistenza*v*abs(v) "Resistance to motion";
  Modelica.Mechanics.Translational.Sources.Force resistenza "Applies -R to the mass"
    annotation (Placement(transformation(extent={{65,-16},{25,16}})));

equation
  connect(flange, massa.flange_a)
    annotation (Line(points={{-100,0},{-50,0}}, color={0,127,0}, thickness=0.25));
  connect(resistenza.flange, massa.flange_b)
    annotation (Line(points={{25,0},{0,0}}, color={0,127,0}, thickness=0.25));
  resistenza.f = -R;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Polygon(points={{-95,10},{95,10},{70,-45},{-80,-45},{-95,10}}, lineColor={0,0,0}, fillColor={60,80,120}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-82,45},{-55,10}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-48,40},{-28,10}}, lineColor={0,0,0}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-27,40},{-7,10}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-6,30},{14,10}}, lineColor={0,0,0}, fillColor={255,200,60}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{15,40},{35,10}}, lineColor={0,0,0}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{36,30},{56,10}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{57,22},{77,10}}, lineColor={0,0,0}, fillColor={255,200,60}, fillPattern=FillPattern.Solid),
      Line(points={{-100,-63},{-87.5,-47},{-75,-63},{-62.5,-47},{-50,-63},{-37.5,-47},{-25,-63},{-12.5,-47},{0,-63},{12.5,-47},{25,-63},{37.5,-47},{50,-63},{62.5,-47},{75,-63},{87.5,-47},{100,-63}}, color={0,127,255}, thickness=0.5, smooth=Smooth.Bezier),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Text(extent={{-95,-45},{95,-59}}, textColor={0,0,0}, textString="m (1 + m_a) dv/dt = thrust - R"),
      Text(extent={{-95,-63},{95,-77}}, textColor={0,0,0}, textString="R = k v |v|")}));
end Hull;
