within SeaCoreTP.SteamGenerator.Examples;
model TestHelicalSteamGenerator
  "SeaCoreTP once-through SG module (90 MW) with the primary in counter-flow on the shell: steady state, feedwater step -10 %"
  extends Modelica.Icons.Example;
  package Medium = ThermoPower.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator d;
  parameter Integer n = 20 "Nodes";
  parameter SI.Temperature T_caldo = 583.15 "Primary at the inlet (310 °C)";
  parameter SI.Time t_gradino = 300 "Feedwater step -10 %";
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
    "Primary on the shell, from top to bottom (SeaCore Pipe, as in the SeaCore bench and in the F3 sectors)";
  ThermoPower.Water.SinkPressure primarioOut(redeclare package Medium = Medium, p0=15.45e6,
    h=Medium.specificEnthalpy_pT(15.45e6, 553.15));
  replaceable model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGenerator
    constrainedby SeaCore.SteamGenerator.Interfaces.OnceThroughModule "SG module" annotation (choicesAllMatching=true);
  SGModule gv(redeclare package Medium = Medium, d=d, n=n, h_start_tubi=d.h_tubi_regime,
    T_parete_start_nodi=d.T_parete_regime);
  ThermoPower.Water.SourceMassFlow alimento(redeclare package Medium = Medium, w0=d.m_vapore, p0=d.p_vapore + 3e5,
    h=Medium.specificEnthalpy_pT(d.p_vapore + 3e5, d.T_alimento), use_in_w0=true);
  Modelica.Blocks.Sources.Step portata(height=-0.1*d.m_vapore, offset=d.m_vapore, startTime=t_gradino)
    "Feedwater: nominal, then -10 %";
  ThermoPower.Water.SinkPressure vapore(redeclare package Medium = Medium, p0=d.p_vapore,
    h=Medium.specificEnthalpy_pT(d.p_vapore, 573.15));
  SI.HeatFlowRate Q_primario = d.m_primario*(primarioIn.h - primario.medium[n].h)
    "Power given by the primary (balance on the fluid)";
  SI.HeatFlowRate Q_secondario = gv.m_vapore_uscita*gv.h_vapore_uscita - portata.y*alimento.h
    "Power received by the secondary (balance on the fluid)";
  SI.Temperature T_primario_out = primario.medium[n].T "Primary at the outlet";
equation
  connect(primarioIn.flange, primario.port_a);
  connect(primario.port_b, primarioOut.flange);
  for i in 1:n loop
    connect(primario.heatPorts[i], gv.heatPorts_primario[n + 1 - i]);
  end for;
  connect(portata.y, alimento.in_w0);
  connect(alimento.flange, gv.port_alimento);
  connect(gv.port_vapore, vapore.flange);
  annotation (experiment(StartTime=0, StopTime=1500, Tolerance=1e-6, Interval=1),
    Documentation(info="<html>
<p>Phase F4: the bench of <code>SeaCore.SteamGenerator.Examples.TestHelicalSteamGenerator</code> with the SeaCoreTP
module (ThermoPower tubes and wall, ThermoPower correlations) and ThermoPower boundaries (A-TP-ARC-04). It starts at
steady state (ThermoPower <code>steadyState</code>, start values from the SeaCore steady profile G-07) instead of the
start-up from full tubes; feedwater step &minus;10 % at 300 s. <code>scripts/test_tp_helical_sg.py</code> checks
the balances and compares with SeaCore.</p>
</html>"));
end TestHelicalSteamGenerator;
