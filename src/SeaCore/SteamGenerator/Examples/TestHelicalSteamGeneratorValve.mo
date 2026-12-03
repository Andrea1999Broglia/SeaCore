within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGeneratorValve
  "Once-through SG module with the turbine admission valve of the ship: steam pressure free, constant feed, valve opening steps (secondary storage, G-15)"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator d;
  parameter SeaCore.Secondary.Data.SecondaryIPWR ds "Steam cycle of one TG (admission valve)";
  parameter Integer n = 20 "Nodes";
  parameter SI.Temperature T_caldo = 583.15 "Primary at the inlet (310 °C)";
  parameter Real apertura0(unit="1") = 0.9 "Initial opening of the admission valve";
  parameter Real gradino(unit="1") = -0.45 "Opening step at 1200 s, back at 2400 s (-0.45: the valve closes to half, the steam pressure rises by about 0.5 MPa)";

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
    "Once-through SG module: finite volume (secondary storage) or quasi-static (no storage)" annotation (choicesAllMatching=true);
  SGModule gv(redeclare package Medium = Medium, d=d, n=n);
  Modelica.Fluid.Sources.MassFlowSource_T alimento(redeclare package Medium = Medium, nPorts=1,
    m_flow=d.m_vapore, T=d.T_alimento) "Constant feedwater: the steam flow above it comes from the stored fluid";
  Modelica.Fluid.Valves.ValveCompressible valvola(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=ds.Kv_ammissione, p_nominal=ds.p_vapore,
    dp_nominal=ds.p_vapore - ds.p_ammissione, m_flow_nominal=ds.m_vapore) "Admission valve of the ship (TurbineLine)";
  Modelica.Blocks.Sources.Pulse apertura(amplitude=gradino, width=50, period=2400, offset=apertura0, startTime=1200)
    "Opening: apertura0, apertura0 + gradino from 1200 to 2400 s";
  Modelica.Fluid.Sources.Boundary_pT camera(redeclare package Medium = Medium, nPorts=1, p=ds.p_ammissione, T=573.15)
    "Steam chest of the turbine at constant pressure";

  SI.HeatFlowRate Q_primario = d.m_primario*(primarioIn.ports[1].h_outflow - primario.medium[n].h)
    "Power given by the primary (balance on the fluid)";
  SI.MassFlowRate m_vapore = valvola.m_flow "Steam flow through the valve";
  SI.AbsolutePressure p_vapore = valvola.port_a.p "Steam pressure at the module outlet";
  SI.Mass M_accumulo(start=0, fixed=true)
    "Integral of steam flow minus feed flow: the steam given (> 0) or taken (< 0) by the fluid stored in the tubes";

equation
  der(M_accumulo) = valvola.m_flow - alimento.m_flow;
  connect(primarioIn.ports[1], primario.port_a);
  connect(primario.port_b, primarioOut.ports[1]);
  for i in 1:n loop
    connect(primario.heatPorts[i], gv.heatPorts_primario[n + 1 - i]);
  end for;
  connect(alimento.ports[1], gv.port_alimento);
  connect(gv.port_vapore, valvola.port_a);
  connect(valvola.port_b, camera.ports[1]);
  connect(apertura.y, valvola.opening);

  annotation (experiment(StartTime=0, StopTime=3600, Tolerance=1e-6, Interval=1), Documentation(info="<html>
<p>The bench of <code>TestHelicalSteamGenerator</code> with the steam pressure left free: the module discharges through
the admission valve of the ship (<code>TurbineLine.valvola</code>, Kv 785) into a steam chest at 5.3 MPa, with
constant feedwater and primary. The valve closes from 0.9 to 0.45 at 1200 s, so that the steam pressure rises by about
0.5 MPa (the order of the swings of the ship), and opens back at 2400 s. With the finite-volume module the steam
pressure is a state of the tube fluid, which is compressed and condenses when the pressure rises (the steam flow falls
below the feed flow) and flashes when it falls (the steam flow exceeds the feed flow); with the quasi-static module (no storage on the water side) the steam flow equals the feed flow and the
pressure follows the valve at once. The difference measures what the ship gives up with the quasi-static module.</p>
</html>"));
end TestHelicalSteamGeneratorValve;
