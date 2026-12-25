within SeaCoreTP.SteamGenerator.Examples;
model TestUTubeSteamGenerator
  "Isolated SeaCoreTP U-tube SG: imposed primary (560 kg/s at 310 °C), steam valve; opening step (shrink & swell), as SeaCore.SteamGenerator.Examples.TestUTubeSteamGenerator"
  extends Modelica.Icons.Example;
  package Medium = ThermoPower.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.SteamGenerator.Data.UTubeSteamGenerator d;
  parameter Integer nGV = 5 "Nodes per tube leg";
  parameter SI.Area A_tubi = d.N_tubi*Modelica.Constants.pi*d.D_i^2/4 "Primary-side flow area";
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave;

  // Primary side: the U-tubes of the SeaCoreTP two-loop primary (SeaCore Pipe with Dittus-Boelter)
  ThermoPower.Water.SourceMassFlow primarioIn(redeclare package Medium = Medium, w0=560, p0=15.6e6,
    h=Medium.specificEnthalpy_pT(15.6e6, 583.15));
  SeaCore.ThermalHydraulics.Pipe salita(redeclare package Medium = Medium, nNodi=nGV, r_a={0, 3.5, 0},
    r_b={0, 3.5, 6}, L=d.L_tubo/2, A=A_tubi, D_h=d.D_i, dp_nom=1e5, m_flow_nom=560,
    scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter, n_Pr=0.3,
    p_a_start=15.6e6, T_start=573.15, m_flow_start=560);
  SeaCore.ThermalHydraulics.Pipe discesa(redeclare package Medium = Medium, nNodi=nGV, r_a={0, 3.5, 6},
    r_b={0, 3.5, 0}, L=d.L_tubo/2, A=A_tubi, D_h=d.D_i, dp_nom=1e5, m_flow_nom=560,
    scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter, n_Pr=0.3,
    p_a_start=15.5e6, T_start=558.15, m_flow_start=560);
  ThermoPower.Water.SinkPressure primarioOut(redeclare package Medium = Medium, p0=15.4e6,
    h=Medium.specificEnthalpy_pT(15.4e6, 553.15));

  SeaCoreTP.SteamGenerator.UTubeSteamGenerator gv(redeclare package Medium = Medium, d=d, n=2*nGV);

  // Secondary side: ThermoPower steam valve to the turbine chest, feedwater with level correction
  ThermoPower.Water.ValveVap valvola(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=360, pnom=d.p_nom, dpnom=1e6, wnom=d.m_vapore_nom, rhonom=Medium.dewDensity(Medium.setSat_p(d.p_nom)));
  ThermoPower.Water.SinkPressure turbina(redeclare package Medium = Medium, p0=4.5e6, h=2.8e6);
  Modelica.Blocks.Sources.Step apertura(height=0.1, offset=0.9, startTime=100) "Opening step +10 % at 100 s";
  ThermoPower.Water.SourceMassFlow alimento(redeclare package Medium = Medium, use_in_w0=true, p0=d.p_nom,
    use_T=true, T=d.T_alimento);
  Modelica.Blocks.Sources.RealExpression portataAlimento(y=gv.secondario.q_s + 10*(d.livello_nom - gv.livello))
    "Feedwater = steam + 10 (kg/s)/m of level error";

  SI.HeatFlowRate Q_prim = salita.m_flow[1]*inStream(salita.port_a.h_outflow) - discesa.m_flow[nGV + 1]*discesa.medium[nGV].h
    "Power given by the primary (balance at the ports)";
equation
  connect(primarioIn.flange, salita.port_a);
  connect(salita.port_b, discesa.port_a);
  connect(discesa.port_b, primarioOut.flange);
  for i in 1:nGV loop
    connect(salita.heatPorts[i], gv.heatPorts_primario[i]);
    connect(discesa.heatPorts[i], gv.heatPorts_primario[nGV + i]);
  end for;
  connect(gv.port_vapore, valvola.inlet);
  connect(valvola.outlet, turbina.flange);
  connect(apertura.y, valvola.theta);
  connect(alimento.flange, gv.port_alimento);
  connect(portataAlimento.y, alimento.in_w0);
  annotation (experiment(StartTime=0, StopTime=400, Tolerance=1e-7, Interval=0.1));
end TestUTubeSteamGenerator;
