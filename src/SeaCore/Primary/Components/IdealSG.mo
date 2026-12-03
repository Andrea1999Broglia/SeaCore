within SeaCore.Primary.Components;
model IdealSG "Ideal secondary side of an SG: imposed temperature, conductance UA distributed over the tube nodes"
  import Modelica.Units.SI;

  parameter Integer n = 10 "Number of heat ports (tube nodes)";
  parameter SI.ThermalConductance UA "Global primary-secondary conductance";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b heatPorts[n] "Towards the tubes of the primary side";
  Modelica.Blocks.Interfaces.RealInput T_sec(unit="K") "Temperature of the secondary side (saturation)";

  Modelica.Thermal.HeatTransfer.Components.ThermalConductor conduttanza[n](each G=UA/n);
  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature secondario;
  SI.HeatFlowRate Q = -sum(heatPorts.Q_flow) "Power received by the secondary";

equation
  connect(T_sec, secondario.T);
  for i in 1:n loop
    connect(heatPorts[i], conduttanza[i].port_a);
    connect(conduttanza[i].port_b, secondario.port);
  end for;

  annotation (Documentation(info="<html>
<p>Ideal heat sink for the tests of the primary, independent of the steam generator model:
Q_i = UA/n (T_primary,i - T_sec).</p>
</html>"));
end IdealSG;
