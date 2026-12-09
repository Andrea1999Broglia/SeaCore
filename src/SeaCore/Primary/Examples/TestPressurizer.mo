within SeaCore.Primary.Examples;
model TestPressurizer "Isolated pressurizer: insurge, outsurge, heaters and spray; comparison with the adiabatic case"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.Primary.Components.Pressurizer prz(redeclare package Medium = Medium,
    V=8, A=2, Q_perdite=50e3) "Data: docs/ASSUMPTIONS.md";
  SeaCore.Primary.Components.Pressurizer adiabatico(redeclare package Medium = Medium,
    V=8, A=2, tau_ev=1e9, tau_cond=1e9, tau_sh=1e9) "Same inputs, without exchanges between the regions and without losses";
  Modelica.Fluid.Sources.MassFlowSource_T surge2(redeclare package Medium = Medium, nPorts=1,
    use_m_flow_in=true, T=583.15);
  Modelica.Fluid.Sources.MassFlowSource_T spray2(redeclare package Medium = Medium, nPorts=1,
    use_m_flow_in=true, T=553.15);

  // Surge: +20 kg/s at 310 °C from 10 to 40 s (insurge), -20 kg/s from 70 to 100 s (outsurge)
  Modelica.Fluid.Sources.MassFlowSource_T surge(redeclare package Medium = Medium, nPorts=1,
    use_m_flow_in=true, T=583.15);
  Modelica.Blocks.Sources.CombiTimeTable w_surge(table=[0, 0; 10, 0; 10, 20; 40, 20; 40, 0; 70, 0; 70, -20; 100, -20;
    100, 0; 300, 0], smoothness=Modelica.Blocks.Types.Smoothness.LinearSegments);
  // Spray: 5 kg/s at 280 °C from 200 to 230 s
  Modelica.Fluid.Sources.MassFlowSource_T spray(redeclare package Medium = Medium, nPorts=1,
    use_m_flow_in=true, T=553.15);
  Modelica.Blocks.Sources.CombiTimeTable w_spray(table=[0, 0; 200, 0; 200, 5; 230, 5; 230, 0; 300, 0],
    smoothness=Modelica.Blocks.Types.Smoothness.LinearSegments);
  // Heaters: compensate the losses, +500 kW from 130 to 170 s
  Modelica.Blocks.Sources.CombiTimeTable Q_risc(table=[0, 50e3; 130, 50e3; 130, 550e3; 170, 550e3; 170, 50e3; 300, 50e3],
    smoothness=Modelica.Blocks.Types.Smoothness.LinearSegments);

  SI.Energy E_in(start=0, fixed=true) "Energy entered through the ports and the heaters, minus the losses";
  SI.Mass M_in(start=0, fixed=true) "Mass entered through the ports";

equation
  connect(surge.ports[1], prz.port_surge);
  connect(spray.ports[1], prz.port_spray);
  connect(w_surge.y[1], surge.m_flow_in);
  connect(w_spray.y[1], spray.m_flow_in);
  connect(Q_risc.y[1], prz.Q_riscaldatori);
  connect(surge2.ports[1], adiabatico.port_surge);
  connect(spray2.ports[1], adiabatico.port_spray);
  connect(w_surge.y[1], surge2.m_flow_in);
  connect(w_spray.y[1], spray2.m_flow_in);
  adiabatico.Q_riscaldatori = 0;
  der(M_in) = prz.w_surge + prz.w_spray;
  der(E_in) = prz.w_surge*actualStream(prz.port_surge.h_outflow) + prz.w_spray*actualStream(prz.port_spray.h_outflow)
    + prz.Q_riscaldatori - prz.Q_perdite;

  annotation (experiment(StartTime=0, StopTime=300, Tolerance=1e-8, Interval=0.1));
end TestPressurizer;
