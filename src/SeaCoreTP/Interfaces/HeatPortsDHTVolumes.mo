within SeaCoreTP.Interfaces;
model HeatPortsDHTVolumes "Adapter: N MSL heat ports (one per volume) to a ThermoPower DHTVolumes terminal of N volumes"
  parameter Integer N(min=1) = 1 "Number of volumes";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts[N] "MSL side, one port per volume"
    annotation (Placement(transformation(extent={{-10,40},{10,60}})));
  ThermoPower.Thermal.DHTVolumes DHT_port(N=N) "ThermoPower side"
    annotation (Placement(transformation(extent={{-40,-60},{40,-40}})));
equation
  for i in 1:N loop
    DHT_port.T[i] = heatPorts[i].T;
    DHT_port.Q[i] + heatPorts[i].Q_flow = 0;
  end for;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,40},{100,-40}}, lineColor={0,0,0}, fillColor={255,235,215}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,25},{90,-25}}, textColor={0,0,0}, textString="MSL / TP"),
      Text(extent={{-150,-70},{150,-110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,16}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,40},{100,-40}}, lineColor={0,0,0}, fillColor={255,235,215}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,25},{90,-25}}, textColor={0,0,0}, textString="MSL / TP"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="MSL heat ports to a ThermoPower terminal", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="T_i equal, Q_i + Q_port,i = 0", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="one port per volume", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Volume-by-volume version of <code>ThermoPower.Thermal.HT_DHTVolumes</code> (which imposes one uniform temperature
on all volumes): temperature and heat flow of volume <i>i</i> of the ThermoPower terminal are those of heat port
<i>i</i>. Compatibility component (TP-D-04).</p>
</html>"));
end HeatPortsDHTVolumes;
