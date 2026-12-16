within SeaCore.Electrical.Components;
model Generator "Turbogenerator on the equivalent switchboard: ideal converter v = k w with loss resistance"
  import Modelica.Units.SI;
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid() "Grid data";

  Modelica.Mechanics.Rotational.Interfaces.Flange_a flange "Shaft (from the turbine)"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Electrical.Analog.Interfaces.PositivePin p "Switchboard, positive pole"
    annotation (Placement(transformation(extent={{90,30},{110,50}})));
  Modelica.Electrical.Analog.Interfaces.NegativePin n "Switchboard, negative pole"
    annotation (Placement(transformation(extent={{-10,-110},{10,-90}})));

  Modelica.Electrical.Analog.Basic.RotationalEMF emf(k=dr.k_EMF) "v = k w, torque = k i"
    annotation (Placement(transformation(extent={{25,-25},{-25,25}})));
  Modelica.Electrical.Analog.Basic.Resistor perdite(R=dr.R_generatore) "Losses (efficiency at full power)"
    annotation (Placement(transformation(extent={{31,26},{59,54}})));
  Modelica.Mechanics.Rotational.Components.Fixed statore
    annotation (Placement(transformation(extent={{-54,-44},{-36,-26}})));

  SI.Power P_meccanica = flange.tau*der(flange.phi) "Mechanical power received";
  SI.Power P_elettrica = (p.v - n.v)*(-p.i) "Electrical power delivered to the switchboard";
  SI.Frequency f = der(flange.phi)/(2*Modelica.Constants.pi) "Frequency (2 poles)";

equation
  connect(flange, emf.flange)
    annotation (Line(points={{-100,0},{-25,0}}, color={0,0,0}, thickness=0.5));
  connect(emf.support, statore.flange)
    annotation (Line(points={{25,0},{45,0},{45,-35},{-45,-35}}, color={0,0,0}, thickness=0.5));
  connect(emf.p, perdite.p)
    annotation (Line(points={{0,25},{0,40},{31,40}}, color={0,0,255}, thickness=0.5));
  connect(perdite.n, p)
    annotation (Line(points={{59,40},{100,40}}, color={0,0,255}, thickness=0.5));
  connect(emf.n, n)
    annotation (Line(points={{0,-25},{0,-100}}, color={0,0,255}, thickness=0.5));

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{-100,0},{-80,0}}, color={135,135,135}, thickness=3),
      Line(points={{70,40},{100,40}}, color={0,0,255}, thickness=0.5),
      Line(points={{0,-80},{0,-100}}, color={0,0,255}, thickness=0.5),
      Ellipse(extent={{-80,80},{80,-80}}, lineColor={0,0,0}, fillColor={255,255,220}, fillPattern=FillPattern.Solid),
      Text(extent={{-60,45},{60,-45}}, textColor={0,0,0}, textString="G", textStyle={TextStyle.Bold}),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}})),
    Documentation(info="<html>
<p>Active-power balance: P_mechanical = P_electrical + R i^2. The switchboard voltage is proportional to the
speed (hence to the frequency): generators in parallel stay synchronised, with a stiffness given by R.
The rotor inertia must be placed on the shaft (<code>Rotational.Components.Inertia</code>).</p>
</html>"));
end Generator;
