within SeaCoreTP.Primary.Examples;
partial model BaseLoopPrimary
  "Test bench of the SeaCoreTP two-loop primary: ideal SGs at imposed temperature, pumps on, rods fixed (as SeaCore.Primary.Examples.BaseLoopPrimary)"
  extends Modelica.Icons.Example;
  parameter SeaCore.Primary.Data.LoopPrimary dp;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave;
  SeaCoreTP.Primary.LoopPrimary primario(dp=dp);
  SeaCore.Primary.Components.IdealSG gv1(n=2*dp.nNodi_gv, UA=dp.UA_gv);
  SeaCore.Primary.Components.IdealSG gv2(n=2*dp.nNodi_gv, UA=dp.UA_gv);
  Modelica.Blocks.Sources.Constant z_cmd(k=primario.z_barre_start);
  Modelica.Blocks.Sources.Constant Q_risc(k=dp.Q_perdite_prz) "Heaters = losses";
  Modelica.Blocks.Sources.Constant spray(k=0) "Spray closed";
equation
  connect(gv1.heatPorts, primario.heatPorts_gv1);
  connect(gv2.heatPorts, primario.heatPorts_gv2);
  connect(z_cmd.y, primario.z_cmd);
  connect(Q_risc.y, primario.Q_riscaldatori);
  connect(spray.y, primario.apertura_spray);
end BaseLoopPrimary;
