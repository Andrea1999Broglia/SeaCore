within SeaCoreTP.SteamGenerator.Examples;
model LoopPrimaryWithSG
  "SeaCoreTP two-loop primary with the two U-tube SGs: steady state at full power, steam to the turbine chest (as SeaCore.SteamGenerator.Examples.LoopPrimaryWithSG)"
  extends Modelica.Icons.Example;
  package Medium = ThermoPower.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.Primary.Data.LoopPrimary dp;
  parameter SeaCore.SteamGenerator.Data.UTubeSteamGenerator dgv;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave;
  SeaCoreTP.Primary.LoopPrimary primario(dp=dp, scambioGV=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter);
  SeaCoreTP.SteamGenerator.UTubeSteamGenerator gv[2](redeclare each package Medium = Medium, each d=dgv,
    each n=2*dp.nNodi_gv, r={{0, dp.y_gv, 3}, {0, -dp.y_gv, 3}});
  ThermoPower.Water.ValveVap valvola[2](redeclare each package Medium = Medium, each CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    each Kv=360, each pnom=dgv.p_nom, each dpnom=1e6, each wnom=dgv.m_vapore_nom,
    each rhonom=Medium.dewDensity(Medium.setSat_p(dgv.p_nom))) "Admission valves (the turbine is a boundary condition here)";
  ThermoPower.Water.SinkPressure turbina[2](redeclare each package Medium = Medium, each p0=4.5e6, each h=2.8e6);
  ThermoPower.Water.SourceMassFlow alimento[2](redeclare each package Medium = Medium, each use_in_w0=true, each p0=dgv.p_nom,
    each use_T=true, each T=dgv.T_alimento);
  Modelica.Blocks.Sources.RealExpression portataAlimento[2](y={gv[k].secondario.q_s
    + 10*(dgv.livello_nom - gv[k].livello) for k in 1:2}) "Feedwater = steam + level correction";
  Modelica.Blocks.Sources.Constant apertura(k=0.9);
  Modelica.Blocks.Sources.Constant z_cmd(k=primario.z_barre_start);
  Modelica.Blocks.Sources.Constant Q_risc(k=dp.Q_perdite_prz);
  Modelica.Blocks.Sources.Constant spray(k=0);
  Modelica.Blocks.Sources.BooleanConstant pompe[2](each k=true);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
  SI.Power Q_vapore[2] = {gv[k].secondario.q_s*gv[k].secondario.h_s - gv[k].secondario.q_f*gv[k].secondario.h_f
    for k in 1:2} "Power carried away by the steam (minus the feedwater enthalpy)";
equation
  connect(gv[1].heatPorts_primario, primario.heatPorts_gv1);
  connect(gv[2].heatPorts_primario, primario.heatPorts_gv2);
  for k in 1:2 loop
    connect(gv[k].port_vapore, valvola[k].inlet);
    connect(valvola[k].outlet, turbina[k].flange);
    connect(apertura.y, valvola[k].theta);
    connect(alimento[k].flange, gv[k].port_alimento);
    connect(portataAlimento[k].y, alimento[k].in_w0);
  end for;
  connect(z_cmd.y, primario.z_cmd);
  connect(Q_risc.y, primario.Q_riscaldatori);
  connect(spray.y, primario.apertura_spray);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-7, Interval=0.1));
end LoopPrimaryWithSG;
