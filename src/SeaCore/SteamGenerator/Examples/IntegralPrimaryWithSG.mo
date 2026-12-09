within SeaCore.SteamGenerator.Examples;
model IntegralPrimaryWithSG
  "Integral primary (iPWR) with the two once-through SG modules: steady state at full power (SGs from the steady-state profile of the design point)"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.Primary.Data.IntegralPrimary dp;
  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator dgv;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.Primary.IntegralPrimary primario(redeclare package Medium = Medium, dp=dp, dgv=dgv,
    scambioGV=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter,
    pompa(each nu(start=dp.m_flow_nom/(dp.nPompe*dp.m_flow_pompa))))
    "Start value of the relative pump flow at the nominal flow: Dymola iterates on nu at initialization and without it
     starts from zero flow, where its Newton iterations leave the IF97 range";
  replaceable model SGModule = SeaCore.SteamGenerator.HelicalSteamGenerator
    constrainedby SeaCore.SteamGenerator.Interfaces.OnceThroughModule
    "Once-through SG module: finite volume (reference) or quasi-static" annotation (choicesAllMatching=true);
  SGModule gv[2](redeclare each package Medium = Medium,
    each d=dgv, each n=dp.nNodi_gv, each h_start_tubi=dgv.h_tubi_regime, each T_parete_start_nodi=dgv.T_parete_regime,
    r_ingresso={{0, dp.y_gv, dp.z_gv_basso}, {0, -dp.y_gv, dp.z_gv_basso}}) "SG modules (one per sector and per TG)";
  Modelica.Fluid.Sources.MassFlowSource_T alimento[2](redeclare each package Medium = Medium, each nPorts=1,
    each m_flow=dgv.m_vapore, each T=dgv.T_alimento) "Feedwater at the nominal flow";
  Modelica.Fluid.Sources.Boundary_pT vapore(redeclare package Medium = Medium, nPorts=2, p=dgv.p_vapore, T=573.15)
    "Turbine chest at imposed pressure";
  Modelica.Blocks.Sources.Constant z_cmd(k=primario.z_barre_start) "Rods fixed, as in PrimarioConGV";
  Modelica.Blocks.Sources.Constant Q_risc(k=dp.Q_perdite_prz);
  Modelica.Blocks.Sources.Constant spray(k=0);
  Modelica.Blocks.Sources.BooleanConstant pompe[dp.nPompe](each k=true);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);

  SI.Power Q_vapore[2] = {gv[k].m_vapore_uscita*gv[k].h_vapore_uscita
    - dgv.m_vapore*alimento[k].ports[1].h_outflow for k in 1:2} "Power carried away by the steam (minus the feedwater)";

equation
  for i in 1:dp.nNodi_gv loop
    // counter-flow: node i of the shell (from the top) faces node nNodi_gv + 1 - i of the tubes (from the bottom)
    connect(primario.heatPorts_gv1[i], gv[1].heatPorts_primario[dp.nNodi_gv + 1 - i]);
    connect(primario.heatPorts_gv2[i], gv[2].heatPorts_primario[dp.nNodi_gv + 1 - i]);
  end for;
  for k in 1:2 loop
    connect(alimento[k].ports[1], gv[k].port_alimento);
    connect(gv[k].port_vapore, vapore.ports[k]);
  end for;
  connect(z_cmd.y, primario.z_cmd);
  connect(Q_risc.y, primario.Q_riscaldatori);
  connect(spray.y, primario.apertura_spray);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);

  annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-6, Interval=0.5));
end IntegralPrimaryWithSG;
