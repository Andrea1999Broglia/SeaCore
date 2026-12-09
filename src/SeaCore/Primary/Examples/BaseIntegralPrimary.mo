within SeaCore.Primary.Examples;
partial model BaseIntegralPrimary
  "Test bench of the integral primary (iPWR): ideal SGs at imposed temperature, heaters = losses, spray closed, rods fixed"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  parameter SeaCore.Primary.Data.IntegralPrimary dp;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.Primary.IntegralPrimary primario(redeclare package Medium = Medium, dp=dp);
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
