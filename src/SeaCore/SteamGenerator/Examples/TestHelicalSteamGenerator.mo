within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGenerator
  "Once-through SG module (iPWR, 90 MW) with the primary in counter-flow on the shell: start-up from full tubes and steady state"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator d;
  parameter Integer n = 20 "Nodes";
  parameter SI.Temperature T_caldo = 583.15 "Primary at the inlet (310 °C, hot leg of the two-loop PWR)";

  inner SeaCore.Environment.ShipMotion nave;

  Modelica.Fluid.Sources.MassFlowSource_T primarioIn(redeclare package Medium = Medium, nPorts=1,
    m_flow=d.m_primario, T=T_caldo);
  SeaCore.ThermalHydraulics.Pipe primario(redeclare package Medium = Medium, nNodi=n,
    r_a=gv.r_uscita, r_b=gv.r_ingresso, L=d.H, A=d.A_primario, D_h=d.D_h_primario, A_scambio=gv.A_parete,
    scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter, n_Pr=0.3,
    dp_nom=d.dp_primario, m_flow_nom=d.m_primario, m_flow_small=0.01*d.m_primario,
    p_a_start=15.5e6, p_b_start=15.45e6, T_start=568.15, m_flow_start=d.m_primario)
    "Primary on the shell, from top to bottom";
  Modelica.Fluid.Sources.Boundary_pT primarioOut(redeclare package Medium = Medium, nPorts=1, p=15.45e6, T=553.15);

  replaceable model SGModule = SeaCore.SteamGenerator.HelicalSteamGenerator
    constrainedby SeaCore.SteamGenerator.Interfaces.OnceThroughModule
    "Once-through SG module: finite volume (reference) or quasi-static" annotation (choicesAllMatching=true);
  SGModule gv(redeclare package Medium = Medium, d=d, n=n);
  Modelica.Fluid.Sources.MassFlowSource_T alimento(redeclare package Medium = Medium, nPorts=1,
    use_m_flow_in=true, T=d.T_alimento);
  Modelica.Blocks.Sources.Step portata(height=-0.1*d.m_vapore, offset=d.m_vapore, startTime=1200)
    "Feedwater: nominal, then -10 % at 1200 s";
  Modelica.Fluid.Sources.Boundary_pT vapore(redeclare package Medium = Medium, nPorts=1, p=d.p_vapore, T=573.15);

  SI.HeatFlowRate Q_primario = d.m_primario*(primarioIn.ports[1].h_outflow - primario.medium[n].h)
    "Power given by the primary (balance on the fluid)";
  SI.HeatFlowRate Q_secondario = gv.m_vapore_uscita*gv.h_vapore_uscita - alimento.m_flow_in*alimento.ports[1].h_outflow
    "Power received by the secondary (balance on the fluid)";
  SI.Temperature T_primario_out = primario.medium[n].T "Primary at the outlet";

equation
  connect(primarioIn.ports[1], primario.port_a);
  connect(primario.port_b, primarioOut.ports[1]);
  for i in 1:n loop
    connect(primario.heatPorts[i], gv.heatPorts_primario[n + 1 - i]);
  end for;
  connect(portata.y, alimento.m_flow_in);
  connect(alimento.ports[1], gv.port_alimento);
  connect(gv.port_vapore, vapore.ports[1]);

  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGenerator;
