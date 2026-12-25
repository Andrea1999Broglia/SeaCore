within SeaCoreTP.SteamGenerator.Examples;
model TestHelicalSteamGeneratorValve
  "SeaCoreTP once-through SG module with the turbine admission valve of the ship (ThermoPower ValveVap): steam pressure free, constant feed, valve opening steps (dual of SeaCore TestHelicalSteamGeneratorValve, G-15)"
  extends Modelica.Icons.Example;
  package Medium = ThermoPower.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator d;
  parameter SeaCore.Secondary.Data.SecondaryIPWR ds "Steam cycle of one TG (admission valve)";
  parameter Integer n = 20 "Nodes";
  parameter SI.Temperature T_caldo = 583.15 "Primary at the inlet (310 degC)";
  parameter Real apertura0(unit="1") = 0.9 "Initial opening of the admission valve";
  parameter Real gradino(unit="1") = -0.45 "Opening step at 1200 s, back at 2400 s";
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave;
  ThermoPower.Water.SourceMassFlow primarioIn(redeclare package Medium = Medium, w0=d.m_primario, p0=15.5e6,
    h=Medium.specificEnthalpy_pT(15.5e6, T_caldo));
  SeaCore.ThermalHydraulics.Pipe primario(redeclare package Medium = Medium, nNodi=n,
    r_a=gv.r_uscita, r_b=gv.r_ingresso, L=d.H, A=d.A_primario, D_h=d.D_h_primario, A_scambio=gv.A_parete,
    scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter, n_Pr=0.3,
    dp_nom=d.dp_primario, m_flow_nom=d.m_primario, m_flow_small=0.01*d.m_primario,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.Regime,
    p_a_start=15.5e6, p_b_start=15.45e6, T_start=568.15, m_flow_start=d.m_primario)
    "Primary on the shell, from top to bottom (as TestHelicalSteamGenerator)";
  ThermoPower.Water.SinkPressure primarioOut(redeclare package Medium = Medium, p0=15.45e6,
    h=Medium.specificEnthalpy_pT(15.45e6, 553.15));
  replaceable model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGenerator
    constrainedby SeaCore.SteamGenerator.Interfaces.OnceThroughModule "SG module" annotation (choicesAllMatching=true);
  SGModule gv(redeclare package Medium = Medium, d=d, n=n, h_start_tubi=d.h_tubi_regime,
    T_parete_start_nodi=d.T_parete_regime);
  ThermoPower.Water.SourceMassFlow alimento(redeclare package Medium = Medium, w0=d.m_vapore, p0=d.p_vapore + 3e5,
    h=Medium.specificEnthalpy_pT(d.p_vapore + 3e5, d.T_alimento))
    "Constant feedwater: the steam flow above it comes from the stored fluid";
  ThermoPower.Water.ValveVap valvola(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=ds.Kv_ammissione, pnom=ds.p_vapore, dpnom=ds.p_vapore - ds.p_ammissione, wnom=ds.m_vapore, rhonom=25)
    "Admission valve of the ship, ThermoPower valve as in SeaCoreTP.Secondary.TurbineLine";
  Modelica.Blocks.Sources.Pulse apertura(amplitude=gradino, width=50, period=2400, offset=apertura0, startTime=1200)
    "Opening: apertura0, apertura0 + gradino from 1200 to 2400 s";
  ThermoPower.Water.SinkPressure camera(redeclare package Medium = Medium, p0=ds.p_ammissione,
    h=Medium.specificEnthalpy_pT(ds.p_ammissione, 573.15)) "Steam chest of the turbine at constant pressure";
  SI.HeatFlowRate Q_primario = d.m_primario*(primarioIn.h - primario.medium[n].h)
    "Power given by the primary (balance on the fluid)";
  SI.MassFlowRate m_vapore = valvola.w "Steam flow through the valve";
  SI.AbsolutePressure p_vapore = valvola.inlet.p "Steam pressure at the module outlet";
  Real M_accumulo(unit="kg", start=0, fixed=true)
    "Integral of steam flow minus feed flow: the steam given (> 0) or taken (< 0) by the fluid stored in the tubes";
equation
  der(M_accumulo) = valvola.w - alimento.w0;
  connect(primarioIn.flange, primario.port_a);
  connect(primario.port_b, primarioOut.flange);
  for i in 1:n loop
    connect(primario.heatPorts[i], gv.heatPorts_primario[n + 1 - i]);
  end for;
  connect(alimento.flange, gv.port_alimento);
  connect(gv.port_vapore, valvola.inlet);
  connect(valvola.outlet, camera.flange);
  connect(apertura.y, valvola.theta);
  annotation (experiment(StartTime=0, StopTime=3600, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorValve;
