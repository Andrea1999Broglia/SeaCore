within SeaCoreTP.Reactor.Components;
model FuelPower "Between TANDEM kinetics and TANDEM fuel: the fuel receives an imposed power (decay heat, direct heating)"
  TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.Interfaces.Fission cinetica "To the kinetics (fission power out, Doppler temperature in)"
  annotation (Placement(transformation(extent={{-10,90},{10,110}})));
  TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.Interfaces.Fission combustibile "To the fuel (power in, Doppler temperature out)"
    annotation (Placement(transformation(extent={{-10,-110},{10,-90}})));
  Modelica.Blocks.Interfaces.RealOutput P_fissione(unit="W") "Fission power computed by the kinetics"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Modelica.Blocks.Interfaces.RealInput P_combustibile(unit="W") "Power deposited in the fuel"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
equation
  P_fissione = cinetica.P;
  combustibile.P = P_combustibile;
  cinetica.T_Doppler = combustibile.T_Doppler;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="P fuel"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-6}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="P fuel"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Between TANDEM kinetics and TANDEM fuel", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="P_fission from the kinetics", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="fuel power from outside (decay heat included)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="Doppler temperature from the fuel to the kinetics", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>In the TANDEM core the kinetics and the fuel share one <code>Fission</code> connector: the fuel receives the fission
power. This adapter breaks that link so that the fuel receives the power computed outside (prompt part of the fission
power plus decay heat, minus the part deposited directly in the coolant: A-TP-NEU-02, A-TP-COR-03), while the Doppler
temperature of the fuel still reaches the kinetics. Compatibility component (TP-D-04); TANDEM classes unchanged.</p>
</html>"));
end FuelPower;
