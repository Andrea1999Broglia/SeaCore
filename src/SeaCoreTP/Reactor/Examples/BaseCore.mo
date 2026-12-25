within SeaCoreTP.Reactor.Examples;
partial model BaseCore "Core test bench: imposed inlet flow and temperature, fixed outlet pressure (as SeaCore Reactor.Examples.BaseCore)"
  extends Modelica.Icons.Example;
  parameter SeaCore.Reactor.Data.Core dn;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave;
  SeaCoreTP.Reactor.Core nocciolo(dn=dn);
  ThermoPower.Water.SourceMassFlow ingresso(w0=dn.m_flow_nom, p0=dn.p_nom + dn.dp_nom, use_T=true,
    T=dn.T_ingresso_nom, use_in_T=true);
  ThermoPower.Water.SinkPressure uscita(p0=dn.p_nom);
  Modelica.Blocks.Sources.Constant z_cmd(k=nocciolo.z_barre_start);
equation
  connect(ingresso.flange, nocciolo.port_a);
  connect(nocciolo.port_b, uscita.flange);
  connect(z_cmd.y, nocciolo.z_cmd);
end BaseCore;
