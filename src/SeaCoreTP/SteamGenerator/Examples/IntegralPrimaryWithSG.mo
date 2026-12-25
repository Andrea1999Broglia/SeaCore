within SeaCoreTP.SteamGenerator.Examples;
model IntegralPrimaryWithSG
  "SeaCoreTP integral primary with the two SeaCoreTP once-through SG modules: steady state at full power"
  extends Modelica.Icons.Example;
  package Medium = ThermoPower.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.Primary.Data.IntegralPrimary dp;
  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator dgv;
  parameter SI.SpecificEnthalpy h_start_gv[dp.nNodi_gv] = {948200, 1114100, 1193000, 1253800, 1319300, 1389000, 1463400, 1542700, 1627200, 1717300, 1813300, 1915500, 2024300, 2140200, 2263500, 2394800, 2534300, 2682700, 2829400, 2876500}
    "Start of the tube enthalpies: steady state of this bench in omc (ThermoPower correlations); the SeaCore profile
    dgv.h_tubi_regime leaves the initialization Newton of Dymola outside the IF97 range (L-TP-18)";
  parameter SI.Temperature T_parete_start_gv[dp.nNodi_gv] = {512.3, 537.0, 548.7, 551.7, 552.0, 552.5, 552.9, 553.4, 553.9, 554.4, 555.0, 555.6, 556.2, 556.9, 557.6, 558.4, 559.2, 560.1, 562.2, 574.6}
    "Start of the wall temperatures, as h_start_gv";
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave;
  SeaCoreTP.Primary.IntegralPrimary primario(dp=dp, dgv=dgv,
    gv(each scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter))
    "Sectors with Dittus-Boelter on the shell side instead of the ideal exchange of the F3 benches, as in SeaCore";
  replaceable model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGenerator
    constrainedby SeaCore.SteamGenerator.Interfaces.OnceThroughModule "SG module" annotation (choicesAllMatching=true);
  SGModule gv[2](redeclare each package Medium = Medium,
    each d=dgv, each n=dp.nNodi_gv, each h_start_tubi=h_start_gv, each T_parete_start_nodi=T_parete_start_gv,
    r_ingresso={{0, dp.y_gv, dp.z_gv_basso}, {0, -dp.y_gv, dp.z_gv_basso}}) "SG modules (one per sector and per TG)";
  ThermoPower.Water.SourceMassFlow alimento[2](redeclare each package Medium = Medium, each w0=dgv.m_vapore,
    each p0=dgv.p_vapore + 3e5, each h=Medium.specificEnthalpy_pT(dgv.p_vapore + 3e5, dgv.T_alimento))
    "Feedwater at the nominal flow";
  ThermoPower.Water.SinkPressure vapore[2](redeclare each package Medium = Medium, each p0=dgv.p_vapore,
    each h=Medium.specificEnthalpy_pT(dgv.p_vapore, 573.15)) "Turbine chest at imposed pressure";
  Modelica.Blocks.Sources.Constant z_cmd(k=primario.z_barre_start) "Rods fixed";
  Modelica.Blocks.Sources.Constant Q_risc(k=dp.Q_perdite_prz);
  Modelica.Blocks.Sources.Constant spray(k=0);
  Modelica.Blocks.Sources.BooleanConstant pompe[dp.nPompe](each k=true);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
  SI.Power Q_vapore[2] = {gv[k].m_vapore_uscita*gv[k].h_vapore_uscita - dgv.m_vapore*alimento[k].h for k in 1:2}
    "Power carried away by the steam (minus the feedwater)";
equation
  for i in 1:dp.nNodi_gv loop
    // counter-flow: node i of the shell (from the top) faces node nNodi_gv + 1 - i of the tubes (from the bottom)
    connect(primario.heatPorts_gv1[i], gv[1].heatPorts_primario[dp.nNodi_gv + 1 - i]);
    connect(primario.heatPorts_gv2[i], gv[2].heatPorts_primario[dp.nNodi_gv + 1 - i]);
  end for;
  for k in 1:2 loop
    connect(alimento[k].flange, gv[k].port_alimento);
    connect(gv[k].port_vapore, vapore[k].flange);
  end for;
  connect(z_cmd.y, primario.z_cmd);
  connect(Q_risc.y, primario.Q_riscaldatori);
  connect(spray.y, primario.apertura_spray);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-6, Interval=0.5),
    Documentation(info="<html>
<p>Phase F4: the SeaCore bench <code>SeaCore.SteamGenerator.Examples.IntegralPrimaryWithSG</code> on SeaCoreTP: the F3
primary (TP-D-12, TP-D-13) with Dittus-Boelter on the shell side of the sectors and the two SeaCoreTP modules
(ThermoPower correlations by default; <code>IntegralPrimaryWithSGSC</code> with the SeaCore ones), rods fixed,
feedwater at the nominal flow, steam at imposed pressure, start at steady state.
<code>scripts/test_tp_helical_sg.py</code> checks P_reactor + P_pumps = Q_SG = steam power and compares with SeaCore.</p>
</html>"));
end IntegralPrimaryWithSG;
