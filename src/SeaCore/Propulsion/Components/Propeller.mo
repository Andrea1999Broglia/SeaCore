within SeaCore.Propulsion.Components;
model Propeller "Fixed-pitch B-series propeller: torque on the shaft and thrust on the hull (wake and thrust deduction)"
  import Modelica.Units.SI;
  parameter SeaCore.Propulsion.Data.Ship dn = SeaCore.Propulsion.Data.ContainerShip() "Ship data";
  parameter SI.Density rho = 1025 "Sea-water density";

  Modelica.Mechanics.Rotational.Interfaces.Flange_a asse "Shaft (from the motor)"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Mechanics.Translational.Interfaces.Flange_b scafo "Thrust bearing (towards the hull)"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));

  SI.AngularVelocity w = der(asse.phi) "Shaft speed";
  Real n(unit="1/s") = w/(2*Modelica.Constants.pi) "Revolutions per second";
  SI.Velocity v = der(scafo.s) "Ship speed";
  SI.Velocity Va = (1 - dn.w_scia)*v "Advance speed at the propeller";
  SI.Force T "Propeller thrust";
  SI.Torque Q "Absorbed torque";
  Real J(unit="1") = Va/(noEvent(if abs(n) > 1e-3 then n else 1e-3)*dn.D) "Advance coefficient (diagnostic)";
  SI.Power P_asse = Q*w "Shaft power";
  SI.Power P_spinta = T*Va "Thrust power";

equation
  (T, Q) = SeaCore.Propulsion.Components.propeller4Q(n, Va, rho, dn.D, dn.PD, dn.EAR, dn.Z,
    alfaT=dn.alfaT_inversa, alfaQ=dn.alfaQ_inversa);
  asse.tau = Q;
  scafo.f = -(1 - dn.t_deduzione)*T;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Ellipse(extent={{-18,92},{18,5}}, lineColor={0,0,0}, fillColor={214,170,70}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{-18,-5},{18,-92}}, lineColor={0,0,0}, fillColor={214,170,70}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{5,18},{92,-18}}, lineColor={0,0,0}, fillColor={214,170,70}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{-92,18},{-5,-18}}, lineColor={0,0,0}, fillColor={214,170,70}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{-18,18},{18,-18}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.Solid),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-28}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Ellipse(extent={{-18,92},{18,5}}, lineColor={0,0,0}, fillColor={214,170,70}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{-18,-5},{18,-92}}, lineColor={0,0,0}, fillColor={214,170,70}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{5,18},{92,-18}}, lineColor={0,0,0}, fillColor={214,170,70}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{-92,18},{-5,-18}}, lineColor={0,0,0}, fillColor={214,170,70}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{-18,18},{18,-18}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.Solid),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Wageningen B-series in four quadrants", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="V_a = (1 - w) v", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="(T, Q) = f(n, V_a, D, P/D, EAR, Z)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="shaft torque = Q", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="thrust on the hull = (1 - t) T", horizontalAlignment=TextAlignment.Left)}));
end Propeller;
