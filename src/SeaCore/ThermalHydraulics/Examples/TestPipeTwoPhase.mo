within SeaCore.ThermalHydraulics.Examples;
model TestPipeTwoPhase "Heated vertical pipe at 5.5 MPa: from low quality to 0.7 with a power step; comparison with DynamicPipe"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  parameter Integer n = 10 "Nodes";
  parameter SI.MassFlowRate m_flow = 5;
  parameter SI.AbsolutePressure p = 5.5e6 "Outlet pressure (SG secondary side)";
  parameter SI.Temperature T_in = 523.15 "Subcooled inlet (250 °C; T_sat = 270 °C)";
  parameter SI.Length L = 8 "Height (vertical, upward flow)";
  parameter SI.Diameter D = 0.1;

  inner Modelica.Fluid.System system(energyDynamics=Modelica.Fluid.Types.Dynamics.SteadyStateInitial,
    massDynamics=Modelica.Fluid.Types.Dynamics.SteadyStateInitial);
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.ThermalHydraulics.Pipe tubo(redeclare package Medium = Medium,
    nNodi=n, r_a={0, 0, 0}, r_b={0, 0, L}, A=Modelica.Constants.pi*D^2/4,
    dp_nom=1e4, m_flow_nom=m_flow, p_a_start=p + 3e4, p_b_start=p, T_start=T_in, m_flow_start=m_flow);
  Modelica.Fluid.Pipes.DynamicPipe rif(redeclare package Medium = Medium,
    nNodes=n, length=L, diameter=D, height_ab=L, use_HeatTransfer=true,
    p_a_start=p + 3e4, p_b_start=p, T_start=T_in, m_flow_start=m_flow) "MSL reference";

  Modelica.Fluid.Sources.MassFlowSource_T ingresso1(redeclare package Medium = Medium, nPorts=1, m_flow=m_flow, T=T_in);
  Modelica.Fluid.Sources.MassFlowSource_T ingresso2(redeclare package Medium = Medium, nPorts=1, m_flow=m_flow, T=T_in);
  Modelica.Fluid.Sources.Boundary_pT uscita(redeclare package Medium = Medium, nPorts=2, p=p, T=T_in);

  Modelica.Blocks.Sources.Ramp potenza(height=5e6, offset=1e6, startTime=10, duration=20) "Total power: 1 -> 6 MW";
  Modelica.Blocks.Math.Gain perNodo(k=1/n);
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore1[n];
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore2[n];

  Medium.SaturationProperties sat = Medium.setSat_p(tubo.medium[n].p) "Saturation at the last node";
  Real x_out(unit="1") = (tubo.medium[n].h - Medium.bubbleEnthalpy(sat))/(Medium.dewEnthalpy(sat) - Medium.bubbleEnthalpy(sat))
    "Outlet quality (Tubo)";
  Medium.SaturationProperties sat_rif = Medium.setSat_p(rif.mediums[n].p);
  Real x_out_rif(unit="1") = (rif.mediums[n].h - Medium.bubbleEnthalpy(sat_rif))
    /(Medium.dewEnthalpy(sat_rif) - Medium.bubbleEnthalpy(sat_rif)) "Outlet quality (DynamicPipe)";
  SI.Density d_omogenea = 1/(x_out/Medium.dewDensity(sat) + (1 - x_out)/Medium.bubbleDensity(sat))
    "Density of the homogeneous model at the last node";
  SI.Mass M_tot = sum(tubo.M) "Mass in the Tubo";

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

  annotation (experiment(StartTime=0, StopTime=120, Tolerance=1e-6, Interval=0.1));
end TestPipeTwoPhase;
