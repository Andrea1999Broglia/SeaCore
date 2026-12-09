within SeaCore.Controls.Examples;
model ControlsIPWR
  "iPWR controls without level: integral primary, 2 SG modules, turbine valves; load steps"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.Primary.Data.IntegralPrimary dp;
  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator dgv;
  parameter Real apertura_nom(unit="1") = 0.8 "Nominal opening of the turbine valves";

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  // Plant: as SteamGenerator.Examples.IntegralPrimaryWithSG, with the turbine valves
  SeaCore.Primary.IntegralPrimary primario(redeclare package Medium = Medium, dp=dp, dgv=dgv,
    scambioGV=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter);
  replaceable model SGModule = SeaCore.SteamGenerator.HelicalSteamGenerator
    constrainedby SeaCore.SteamGenerator.Interfaces.OnceThroughModule
    "Once-through SG module: finite volume (reference) or quasi-static" annotation (choicesAllMatching=true);
  SGModule gv[2](redeclare each package Medium = Medium,
    each d=dgv, each n=dp.nNodi_gv, each h_start_tubi=dgv.h_tubi_regime, each T_parete_start_nodi=dgv.T_parete_regime,
    r_ingresso={{0, dp.y_gv, dp.z_gv_basso}, {0, -dp.y_gv, dp.z_gv_basso}});
  Modelica.Fluid.Sources.MassFlowSource_T alimento[2](redeclare each package Medium = Medium, each nPorts=1,
    each use_m_flow_in=true, each T=dgv.T_alimento);
  Modelica.Fluid.Valves.ValveCompressible valvola[2](redeclare each package Medium = Medium,
    each m_flow_nominal=dgv.m_vapore/apertura_nom, each p_nominal=dgv.p_vapore, each dp_nominal=1e6,
    each rho_nominal=Medium.density_pTX(dgv.p_vapore, 569.15, Medium.X_default))
    "Admission valves of the turbines (linear characteristic: nominal flow at the nominal opening; rho_nominal of the
    steam at 296 °C, the default is water at 20 °C)";
  Modelica.Fluid.Sources.Boundary_pT turbina(redeclare package Medium = Medium, nPorts=2, p=dgv.p_vapore - 1e6, T=553.15)
    "Turbine chest";
  Modelica.Blocks.Sources.CombiTimeTable apertura(table=[0, 1; 300, 1; 300, 0.9; 1500, 0.9; 1500, 1; 2700, 1],
    smoothness=Modelica.Blocks.Types.Smoothness.LinearSegments)
    "Relative turbine load: -10 % at 300 s, back at 1500 s";
  Modelica.Blocks.Math.Gain aperturaValvole(k=apertura_nom);

  // Controls
  SeaCore.Controls.FeedwaterControllerOT regAlimento[2](each p_rif=dgv.p_vapore, each usaLimiteSurriscaldamento=true);
  SeaCore.Controls.SuperheatController regSurriscaldamento;
  SeaCore.Controls.MeanTemperatureController regBarre(z_start=primario.z_barre_start, usaCorrezione=true);
  SeaCore.Controls.PressureController regPressione(p_rif=dp.p_nom, Q0=dp.Q_perdite_prz);
  SeaCore.Controls.ProtectionsIPWR protezioni;
  Modelica.Blocks.Sources.RealExpression T_media(y=(primario.nocciolo.T_ingresso + primario.nocciolo.T_uscita)/2);
  Modelica.Blocks.Sources.RealExpression surriscaldamento(y=min(gv[1].surriscaldamento, gv[2].surriscaldamento));
  Modelica.Blocks.Sources.BooleanConstant pompe[dp.nPompe](each k=true);
  Modelica.Blocks.Sources.BooleanConstant scattoTurbine(k=false);

  SI.Power Q_vapore[2] = {gv[k].m_vapore_uscita*gv[k].h_vapore_uscita
    - alimento[k].m_flow_in*alimento[k].ports[1].h_outflow for k in 1:2} "Power carried away by the steam";
  SI.MassFlowRate m_vapore[2] = {gv[k].m_vapore_uscita for k in 1:2} "Steam flow";

equation
  for i in 1:dp.nNodi_gv loop
    connect(primario.heatPorts_gv1[i], gv[1].heatPorts_primario[dp.nNodi_gv + 1 - i]);
    connect(primario.heatPorts_gv2[i], gv[2].heatPorts_primario[dp.nNodi_gv + 1 - i]);
  end for;
  connect(apertura.y[1], aperturaValvole.u);
  for k in 1:2 loop
    connect(alimento[k].ports[1], gv[k].port_alimento);
    connect(gv[k].port_vapore, valvola[k].port_a);
    connect(valvola[k].port_b, turbina.ports[k]);
    connect(aperturaValvole.y, valvola[k].opening);
    regAlimento[k].p_vapore = gv[k].p_vapore;
    regAlimento[k].surriscaldamento = gv[k].surriscaldamento;
    regAlimento[k].potenza_disponibile = primario.P_termica/2;
    regAlimento[k].portata_richiesta = dgv.m_vapore*apertura.y[1] "Demand: relative turbine load";
    connect(regAlimento[k].portata_alimento, alimento[k].m_flow_in);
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
