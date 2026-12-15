within SeaCore.Primary.Components;
model IdealSG "Ideal secondary side of an SG: imposed temperature, conductance UA distributed over the tube nodes"
  import Modelica.Units.SI;

  parameter Integer n = 10 "Number of heat ports (tube nodes)";
  parameter SI.ThermalConductance UA "Global primary-secondary conductance";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b heatPorts[n] "Towards the tubes of the primary side"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Blocks.Interfaces.RealInput T_sec(unit="K") "Temperature of the secondary side (saturation)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=180, origin={110,0})));

  Modelica.Thermal.HeatTransfer.Components.ThermalConductor conduttanza[n](each G=UA/n);
  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature secondario;
  SI.HeatFlowRate Q = -sum(heatPorts.Q_flow) "Power received by the secondary";

equation
  connect(T_sec, secondario.T);
  for i in 1:n loop
    connect(heatPorts[i], conduttanza[i].port_a);
    connect(conduttanza[i].port_b, secondario.port);
  end for;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-80,100},{80,-100}}, lineColor={0,0,0}, fillColor={225,238,255}, fillPattern=FillPattern.Solid, radius=30),
      Text(extent={{-60,30},{60,-30}}, textColor={0,0,0}, textString="T sec"),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Ideal heat sink for the tests of the primary, independent of the steam generator model:
Q_i = UA/n (T_primary,i - T_sec).</p>
</html>"));
end IdealSG;
