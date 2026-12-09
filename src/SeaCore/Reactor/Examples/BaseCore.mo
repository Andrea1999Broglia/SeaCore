within SeaCore.Reactor.Examples;
partial model BaseCore "Core test bench: imposed inlet flow and temperature, fixed outlet pressure"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  parameter SeaCore.Reactor.Data.Core dn;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.Reactor.Core nocciolo(redeclare package Medium = Medium, dn=dn);
  Modelica.Fluid.Sources.MassFlowSource_T ingresso(redeclare package Medium = Medium, nPorts=1,
    use_T_in=true, m_flow=dn.m_flow_nom);
  Modelica.Fluid.Sources.Boundary_pT uscita(redeclare package Medium = Medium, nPorts=1,
    p=dn.p_nom, T=dn.T_uscita_nom);
  Modelica.Blocks.Sources.Constant z_cmd(k=nocciolo.z_barre_start);

equation
  connect(ingresso.ports[1], nocciolo.port_a);
  connect(nocciolo.port_b, uscita.ports[1]);
  connect(z_cmd.y, nocciolo.z_cmd);
end BaseCore;
