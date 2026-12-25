within SeaCoreTP.Controls.Examples;
model ControlsIPWR
  "iPWR controls without level on the SeaCoreTP plant: integral primary, 2 SG modules, ThermoPower turbine valves; load steps (dual of SeaCore.Controls.Examples.ControlsIPWR)"
  extends Modelica.Icons.Example;
  package Medium = ThermoPower.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.Primary.Data.IntegralPrimary dp;
  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator dgv;
  parameter Real apertura_nom(unit="1") = 0.8 "Nominal opening of the turbine valves";
  parameter SI.SpecificEnthalpy h_start_gv[dp.nNodi_gv] = {948200, 1114100, 1193000, 1253800, 1319300, 1389000, 1463400, 1542700, 1627200, 1717300, 1813300, 1915500, 2024300, 2140200, 2263500, 2394800, 2534300, 2682700, 2829400, 2876500}
    "Start of the tube enthalpies: steady state of SteamGenerator.Examples.IntegralPrimaryWithSG (A-TP-NUM-12)";
  parameter SI.Temperature T_parete_start_gv[dp.nNodi_gv] = {512.3, 537.0, 548.7, 551.7, 552.0, 552.5, 552.9, 553.4, 553.9, 554.4, 555.0, 555.6, 556.2, 556.9, 557.6, 558.4, 559.2, 560.1, 562.2, 574.6}
    "Start of the wall temperatures, as h_start_gv";
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave;
  // Plant: as SteamGenerator.Examples.IntegralPrimaryWithSG, with the turbine valves
  SeaCoreTP.Primary.IntegralPrimary primario(dp=dp, dgv=dgv,
    gv(each scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter));
  replaceable model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGenerator
    constrainedby SeaCore.SteamGenerator.Interfaces.OnceThroughModule "SG module" annotation (choicesAllMatching=true);
  SGModule gv[2](redeclare each package Medium = Medium,
    each d=dgv, each n=dp.nNodi_gv, each h_start_tubi=h_start_gv, each T_parete_start_nodi=T_parete_start_gv,
    r_ingresso={{0, dp.y_gv, dp.z_gv_basso}, {0, -dp.y_gv, dp.z_gv_basso}});
  ThermoPower.Water.SourceMassFlow alimento[2](redeclare each package Medium = Medium, each w0=dgv.m_vapore,
    each p0=dgv.p_vapore + 3e5, each h=Medium.specificEnthalpy_pT(dgv.p_vapore + 3e5, dgv.T_alimento),
    each use_in_w0=true);
  ThermoPower.Water.ValveVap valvola[2](redeclare each package Medium = Medium,
    each CvData=ThermoPower.Choices.Valve.CvTypes.OpPoint, each wnom=dgv.m_vapore/apertura_nom, each pnom=dgv.p_vapore,
    each dpnom=1e6, each rhonom=Medium.density_pT(dgv.p_vapore, 569.15))
    "Admission valves of the turbines (linear characteristic: nominal flow at full opening, as SeaCore)";
  ThermoPower.Water.SinkPressure turbina[2](redeclare each package Medium = Medium, each p0=dgv.p_vapore - 1e6,
    each h=Medium.specificEnthalpy_pT(dgv.p_vapore - 1e6, 553.15)) "Turbine chest";
  Modelica.Blocks.Sources.CombiTimeTable apertura(table=[0, 1; 300, 1; 300, 0.9; 1500, 0.9; 1500, 1; 2700, 1],
    smoothness=Modelica.Blocks.Types.Smoothness.LinearSegments)
    "Relative turbine load: -10 % at 300 s, back at 1500 s";
  Modelica.Blocks.Math.Gain aperturaValvole(k=apertura_nom);
  // Controls (SeaCore)
  SeaCore.Controls.FeedwaterControllerOT regAlimento[2](each p_rif=dgv.p_vapore, each usaLimiteSurriscaldamento=true);
  SeaCore.Controls.SuperheatController regSurriscaldamento;
  SeaCore.Controls.MeanTemperatureController regBarre(z_start=primario.z_barre_start, usaCorrezione=true);
  SeaCore.Controls.PressureController regPressione(p_rif=dp.p_nom, Q0=dp.Q_perdite_prz);
  SeaCore.Controls.ProtectionsIPWR protezioni;
  Modelica.Blocks.Sources.RealExpression T_media(y=(primario.nocciolo.T_ingresso + primario.nocciolo.T_uscita)/2);
  Modelica.Blocks.Sources.RealExpression surriscaldamento(y=min(gv[1].surriscaldamento, gv[2].surriscaldamento));
  Modelica.Blocks.Sources.BooleanConstant pompe[dp.nPompe](each k=true);
  Modelica.Blocks.Sources.BooleanConstant scattoTurbine(k=false);
  SI.Power Q_vapore[2] = {gv[k].m_vapore_uscita*gv[k].h_vapore_uscita - regAlimento[k].portata_alimento*alimento[k].h for k in 1:2}
    "Power carried away by the steam";
  SI.MassFlowRate m_vapore[2] = {gv[k].m_vapore_uscita for k in 1:2} "Steam flow";
equation
  for i in 1:dp.nNodi_gv loop
    connect(primario.heatPorts_gv1[i], gv[1].heatPorts_primario[dp.nNodi_gv + 1 - i]);
    connect(primario.heatPorts_gv2[i], gv[2].heatPorts_primario[dp.nNodi_gv + 1 - i]);
  end for;
  connect(apertura.y[1], aperturaValvole.u);
  for k in 1:2 loop
    connect(alimento[k].flange, gv[k].port_alimento);
    connect(gv[k].port_vapore, valvola[k].inlet);
    connect(valvola[k].outlet, turbina[k].flange);
    connect(aperturaValvole.y, valvola[k].theta);
    regAlimento[k].p_vapore = gv[k].p_vapore;
    regAlimento[k].surriscaldamento = gv[k].surriscaldamento;
    regAlimento[k].potenza_disponibile = primario.P_termica/2;
    regAlimento[k].portata_richiesta = dgv.m_vapore*apertura.y[1] "Demand: relative turbine load";
    connect(regAlimento[k].portata_alimento, alimento[k].in_w0);
    protezioni.surriscaldamento_gv[k] = gv[k].surriscaldamento;
  end for;
  connect(surriscaldamento.y, regSurriscaldamento.surriscaldamento);
  connect(regSurriscaldamento.dT_rif, regBarre.correzione);
  connect(T_media.y, regBarre.T_media);
  connect(regBarre.z_cmd, primario.z_cmd);
  regPressione.p = primario.p_prz;
  connect(regPressione.Q_riscaldatori, primario.Q_riscaldatori);
  connect(regPressione.apertura_spray, primario.apertura_spray);
  protezioni.p_prz = primario.p_prz;
  connect(scattoTurbine.y, protezioni.scatto_turbine);
  connect(protezioni.scram, primario.scram_manuale);
  connect(pompe.y, primario.pompa_accesa);
  annotation (experiment(StartTime=0, StopTime=2700, Tolerance=1e-6, Interval=0.5));
end ControlsIPWR;
