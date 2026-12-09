within SeaCore.SteamGenerator.Examples;
model LoopPrimaryWithSG "Two-loop primary with the two steam generators: steady state at full power, steam to the turbine chest"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.Primary.Data.LoopPrimary dp;
  parameter SeaCore.SteamGenerator.Data.UTubeSteamGenerator dgv;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.Primary.LoopPrimary primario(redeclare package Medium = Medium, dp=dp,
    scambioGV=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter);
  SeaCore.SteamGenerator.UTubeSteamGenerator gv[2](redeclare each package Medium = Medium, each d=dgv,
    each n=2*dp.nNodi_gv, r={{0, dp.y_gv, 3}, {0, -dp.y_gv, 3}});
  Modelica.Fluid.Valves.ValveCompressible valvola[2](redeclare each package Medium = Medium,
    each CvData=Modelica.Fluid.Types.CvTypes.Kv, each Kv=360, each p_nominal=dgv.p_nom, each dp_nominal=1e6,
    each m_flow_nominal=dgv.m_vapore_nom) "Admission valves (the turbine is a boundary condition here)";
  Modelica.Fluid.Sources.Boundary_pT turbina(redeclare package Medium = Medium, nPorts=2, p=4.5e6, T=530);
  Modelica.Fluid.Sources.MassFlowSource_T alimento[2](redeclare each package Medium = Medium, each nPorts=1,
    each use_m_flow_in=true, each T=dgv.T_alimento);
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
    connect(gv[k].port_vapore, valvola[k].port_a);
    connect(valvola[k].port_b, turbina.ports[k]);
    connect(apertura.y, valvola[k].opening);
    connect(alimento[k].ports[1], gv[k].port_alimento);
    connect(portataAlimento[k].y, alimento[k].m_flow_in);
  end for;
  connect(z_cmd.y, primario.z_cmd);
  connect(Q_risc.y, primario.Q_riscaldatori);
  connect(spray.y, primario.apertura_spray);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);

  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-7, Interval=0.1));
end LoopPrimaryWithSG;
