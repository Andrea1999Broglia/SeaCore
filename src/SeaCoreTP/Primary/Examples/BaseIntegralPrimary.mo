within SeaCoreTP.Primary.Examples;
partial model BaseIntegralPrimary
  "Test bench of the SeaCoreTP integral primary: ideal SGs at imposed temperature (SeaCore IdealSG), heaters = losses, spray closed, rods fixed"
  extends Modelica.Icons.Example;
  parameter SeaCore.Primary.Data.IntegralPrimary dp;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave;
  SeaCoreTP.Primary.IntegralPrimary primario(dp=dp);
  SeaCore.Primary.Components.IdealSG gv1(n=dp.nNodi_gv, UA=dp.UA_gv);
  SeaCore.Primary.Components.IdealSG gv2(n=dp.nNodi_gv, UA=dp.UA_gv);
  replaceable Modelica.Blocks.Sources.Constant Q_risc(k=dp.Q_perdite_prz) constrainedby Modelica.Blocks.Interfaces.SO
    "Heaters = losses";
  replaceable Modelica.Blocks.Sources.Constant spray(k=0) constrainedby Modelica.Blocks.Interfaces.SO "Spray closed";
  Modelica.Blocks.Sources.Constant z_cmd(k=primario.z_barre_start);
equation
  connect(gv1.heatPorts, primario.heatPorts_gv1);
  connect(gv2.heatPorts, primario.heatPorts_gv2);
  connect(Q_risc.y, primario.Q_riscaldatori);
  connect(spray.y, primario.apertura_spray);
  connect(z_cmd.y, primario.z_cmd);
end BaseIntegralPrimary;
