within SeaCore.SteamGenerator.Examples;
model TestPRHRS
  "Once-through SG module with the PRHRS (as SMART): at steady state, then scram with isolation of steam and feedwater and natural circulation to the tank"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator d;
  parameter SeaCore.SteamGenerator.Data.PRHRS dr;
  parameter Integer n = 20 "SG nodes";
  parameter SI.Time t_scram = 300 "Scram: primary at decay heat, isolation, PRHRS signal";
  parameter SI.MassFlowRate m_primario_residuo = 56
    "Primary after the scram (10 %: pumps stopped, natural circulation); with 295 °C at the inlet the module can receive at most about 9 MW";

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  Modelica.Blocks.Sources.Ramp portataPrimario(height=m_primario_residuo - d.m_primario, offset=d.m_primario,
    startTime=t_scram, duration=30);
  Modelica.Blocks.Sources.Ramp T_primario(height=-15, offset=583.15, startTime=t_scram, duration=30)
    "Primary inlet: 310 -> 295 °C";
  Modelica.Fluid.Sources.MassFlowSource_T primarioIn(redeclare package Medium = Medium, nPorts=1,
    use_m_flow_in=true, use_T_in=true);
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
  SGModule gv(redeclare package Medium = Medium, d=d, n=n,
    h_start_tubi=d.h_tubi_regime, T_parete_start_nodi=d.T_parete_regime);
  SeaCore.SteamGenerator.PRHRS prhrs(redeclare package Medium = Medium, d=dr, r_vapore=gv.r_uscita,
    r_ritorno=gv.r_ingresso, p_start=d.p_vapore);
  Modelica.Blocks.Sources.BooleanExpression segnale(y=time >= t_scram) "PRHRS signal with the scram";

  Modelica.Blocks.Sources.Ramp portataAlimento(height=-d.m_vapore, offset=d.m_vapore, startTime=t_scram + dr.t_ritardo,
    duration=dr.T_valvole) "Main feedwater isolated with the opening of the PRHRS (MFIV)";
  Modelica.Fluid.Sources.MassFlowSource_T alimento(redeclare package Medium = Medium, nPorts=1,
    use_m_flow_in=true, T=d.T_alimento);
  Modelica.Blocks.Sources.Ramp aperturaMSIV(height=-1, offset=1, startTime=t_scram + dr.t_ritardo, duration=dr.T_valvole)
    "Main steam isolated with the opening of the PRHRS (MSIV)";
  Modelica.Fluid.Valves.ValveCompressible msiv(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.OpPoint, m_flow_nominal=d.m_vapore, dp_nominal=1e5, p_nominal=d.p_vapore,
    rho_nominal=Medium.density_pTX(d.p_vapore, 569.5, Medium.X_default))
    "Main steam isolation valve";
  Modelica.Fluid.Sources.Boundary_pT vapore(redeclare package Medium = Medium, nPorts=1, p=d.p_vapore - 1e5, T=573.15)
    "Steam line downstream of the MSIV";

  SI.HeatFlowRate Q_primario = gv.Q_primario "Power from the primary";
  SI.Mass M_chiuso = gv.M_secondario + prhrs.M "Mass of the closed circuit SG + PRHRS (constant after the isolation)";
  SI.Energy U_chiuso = gv.U_secondario + sum(prhrs.lineaVapore.U) + sum(prhrs.scambiatore.U) + sum(prhrs.lineaRitorno.U)
    "Internal energy of the fluid in the closed circuit";

equation
  connect(portataPrimario.y, primarioIn.m_flow_in);
  connect(T_primario.y, primarioIn.T_in);
  connect(primarioIn.ports[1], primario.port_a);
  connect(primario.port_b, primarioOut.ports[1]);
  for i in 1:n loop
    connect(primario.heatPorts[i], gv.heatPorts_primario[n + 1 - i]);
  end for;
  connect(portataAlimento.y, alimento.m_flow_in);
  connect(alimento.ports[1], gv.port_alimento);
  connect(prhrs.port_ritorno, gv.port_alimento);
  connect(gv.port_vapore, prhrs.port_vapore);
  connect(gv.port_vapore, msiv.port_a);
  connect(msiv.port_b, vapore.ports[1]);
  connect(aperturaMSIV.y, msiv.opening);
  connect(segnale.y, prhrs.attivo);

  annotation (experiment(StartTime=0, StopTime=2100, Tolerance=1e-6, Interval=1), Documentation(info="<html>
<p>PRHRS bench (A-SG-09): the SG module starts from the steady-state profile of the design point (A-NUM-09) with nominal
feedwater and steam; at <code>t_scram</code> the primary drops to 10 % of the flow and to 295 °C, and after the signal
delay (5 s, SMART-ITL) main feedwater and steam close and the PRHRS valve opens. Checks: the
natural circulation starts, the power to the tank reaches steady state, constant mass of the closed circuit, energy
balance of the fluid.</p>
</html>"));
end TestPRHRS;
