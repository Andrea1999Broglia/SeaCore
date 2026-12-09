within SeaCore.ThermalHydraulics.Examples;
model TestPipeHeated "Heated horizontal pipe with a power step: comparison with Modelica.Fluid.Pipes.DynamicPipe"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  parameter Integer n = 5 "Nodes";
  parameter SI.MassFlowRate m_flow = 10;
  parameter SI.Temperature T_in = 553.15;
  parameter SI.Length L = 4;
  parameter SI.Diameter D = 0.1;

  inner Modelica.Fluid.System system(energyDynamics=Modelica.Fluid.Types.Dynamics.SteadyStateInitial,
    massDynamics=Modelica.Fluid.Types.Dynamics.SteadyStateInitial);
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.ThermalHydraulics.Pipe tubo(redeclare package Medium = Medium,
    nNodi=n, r_a={0, 0, 0}, r_b={L, 0, 0}, A=Modelica.Constants.pi*D^2/4,
    dp_nom=1e4, m_flow_nom=m_flow, T_start=T_in, m_flow_start=m_flow);
  Modelica.Fluid.Pipes.DynamicPipe rif(redeclare package Medium = Medium,
    nNodes=n, length=L, diameter=D, height_ab=0, use_HeatTransfer=true,
    p_a_start=15.5e6, T_start=T_in, m_flow_start=m_flow) "MSL reference";

  Modelica.Fluid.Sources.MassFlowSource_T ingresso1(redeclare package Medium = Medium, nPorts=1, m_flow=m_flow, T=T_in);
  Modelica.Fluid.Sources.MassFlowSource_T ingresso2(redeclare package Medium = Medium, nPorts=1, m_flow=m_flow, T=T_in);
  Modelica.Fluid.Sources.Boundary_pT uscita(redeclare package Medium = Medium, nPorts=2, p=15.5e6, T=T_in);

  Modelica.Blocks.Sources.Step potenza(height=1e6, offset=1e6, startTime=10) "Total power [W]";
  Modelica.Blocks.Math.Gain perNodo(k=1/n);
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore1[n];
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore2[n];

  SI.Temperature T_out = tubo.medium[n].T "Outlet temperature (Tubo)";
  SI.Temperature T_out_rif = rif.mediums[n].T "Outlet temperature (DynamicPipe)";
  SI.Power Q_assorbito = tubo.m_flow[n + 1]*tubo.medium[n].h - tubo.m_flow[1]*inStream(tubo.port_a.h_outflow)
    "m*(h_out - h_in) computed at the ports";

equation
  connect(ingresso1.ports[1], tubo.port_a);
  connect(tubo.port_b, uscita.ports[1]);
  connect(ingresso2.ports[1], rif.port_a);
  connect(rif.port_b, uscita.ports[2]);
  connect(potenza.y, perNodo.u);
  for i in 1:n loop
    connect(perNodo.y, calore1[i].Q_flow);
    connect(perNodo.y, calore2[i].Q_flow);
    connect(calore1[i].port, tubo.heatPorts[i]);
    connect(calore2[i].port, rif.heatPorts[i]);
  end for;

  annotation (experiment(StartTime=0, StopTime=40, Tolerance=1e-6, Interval=0.1));
end TestPipeHeated;
