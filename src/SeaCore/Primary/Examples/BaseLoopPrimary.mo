within SeaCore.Primary.Examples;
partial model BaseLoopPrimary "Primary test bench: ideal SGs at imposed temperature, pumps on, rods fixed"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  parameter SeaCore.Primary.Data.LoopPrimary dp;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.Primary.LoopPrimary primario(redeclare package Medium = Medium, dp=dp);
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
