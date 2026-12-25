within SeaCoreTP.ThermalHydraulics.Examples;
model TestShipPipeTwoPhase "Heated vertical pipe at 5.5 MPa: from low quality to 0.7 with a power ramp; ShipFlow1DFV2ph against DynamicPipe (dual of SeaCore.ThermalHydraulics.Examples.TestPipeTwoPhase)"
  extends Modelica.Icons.Example;
  import Modelica.Units.SI;
  package Medium = Modelica.Media.Water.StandardWater;
  parameter Integer n = 10 "Volumes";
  parameter SI.MassFlowRate m_flow = 5;
  parameter SI.AbsolutePressure p = 5.5e6 "Outlet pressure (SG secondary side)";
  parameter SI.Temperature T_in = 523.15 "Subcooled inlet (250 degC; T_sat = 270 degC)";
  parameter SI.Length L = 8 "Height (vertical, upward flow)";
  parameter SI.Diameter D = 0.1;
  model RiferimentoMSL "Modelica.Fluid DynamicPipe with its own system object (ThermoPower and MSL both name it system)"
    package Medium = Modelica.Media.Water.StandardWater;
    parameter Integer n;
    parameter SI.MassFlowRate m_flow;
    parameter SI.Temperature T_in;
    parameter SI.AbsolutePressure p;
    parameter SI.Length L;
    parameter SI.Diameter D;
    Modelica.Blocks.Interfaces.RealInput potenza "Total power [W]";
    inner Modelica.Fluid.System system(energyDynamics=Modelica.Fluid.Types.Dynamics.SteadyStateInitial,
      massDynamics=Modelica.Fluid.Types.Dynamics.SteadyStateInitial);
    Modelica.Fluid.Pipes.DynamicPipe rif(redeclare package Medium = Medium, nNodes=n, length=L, diameter=D,
      height_ab=L, use_HeatTransfer=true, p_a_start=p + 3e4, p_b_start=p, T_start=T_in, m_flow_start=m_flow);
    Modelica.Fluid.Sources.MassFlowSource_T ingresso(redeclare package Medium = Medium, nPorts=1, m_flow=m_flow, T=T_in);
    Modelica.Fluid.Sources.Boundary_pT uscita(redeclare package Medium = Medium, nPorts=1, p=p, T=T_in);
    Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore[n];
    Medium.SaturationProperties sat = Medium.setSat_p(rif.mediums[n].p);
    Real x_out(unit="1") = (rif.mediums[n].h - Medium.bubbleEnthalpy(sat))/(Medium.dewEnthalpy(sat) - Medium.bubbleEnthalpy(sat))
      "Outlet quality";
  equation
    connect(ingresso.ports[1], rif.port_a);
    connect(rif.port_b, uscita.ports[1]);
    for i in 1:n loop
      calore[i].Q_flow = potenza/n;
      connect(calore[i].port, rif.heatPorts[i]);
    end for;
  end RiferimentoMSL;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave;
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV2ph tubo(r_a={0, 0, 0}, r_b={0, 0, L}, tubo(N=n + 1, L=L,
    A=Modelica.Constants.pi*D^2/4, omega=Modelica.Constants.pi*D, Dhyd=D, wnom=m_flow,
    FFtype=ThermoPower.Choices.Flow1D.FFtypes.Colebrook, e=1e-4, dpnom=1e4, pstart=p,
    hstartin=1.09e6, hstartout=1.6e6)) "ThermoPower two-phase pipe with the ship's head";
  RiferimentoMSL rif(n=n, m_flow=m_flow, T_in=T_in, p=p, L=L, D=D) "MSL reference";
  ThermoPower.Water.SourceMassFlow ingresso(w0=m_flow, p0=p, use_T=true, T=T_in);
  ThermoPower.Water.SinkPressure uscita(p0=p);
  Modelica.Blocks.Sources.Ramp potenza(height=5e6, offset=1e6, startTime=10, duration=20) "Total power: 1 -> 6 MW";
  SeaCoreTP.Interfaces.HeatPortsDHTVolumes adattatore(N=n);
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore[n];
  Medium.SaturationProperties sat = Medium.setSat_p(tubo.tubo.p) "Saturation at the pipe pressure";
  Real x_out(unit="1") = (tubo.tubo.h[n + 1] - Medium.bubbleEnthalpy(sat))/(Medium.dewEnthalpy(sat) - Medium.bubbleEnthalpy(sat))
    "Outlet quality (ShipFlow1DFV2ph)";
  Real x_out_rif(unit="1") = rif.x_out "Outlet quality (DynamicPipe)";
  SI.Density d_omogenea = 1/(x_out/Medium.dewDensity(sat) + (1 - x_out)/Medium.bubbleDensity(sat))
    "Homogeneous density at the outlet node";
  SI.Mass M_tot = tubo.tubo.M "Mass in the pipe";
  SI.MassFlowRate w_in = tubo.infl.m_flow;
  SI.MassFlowRate w_out = -tubo.outfl.m_flow;
  SI.Power Q_assorbito = w_out*tubo.tubo.h[n + 1] - w_in*tubo.tubo.h[1] "m*(h_out - h_in)";
equation
  connect(ingresso.flange, tubo.infl);
  connect(tubo.outfl, uscita.flange);
  connect(potenza.y, rif.potenza);
  connect(adattatore.DHT_port, tubo.wall);
  for i in 1:n loop
    calore[i].Q_flow = potenza.y/n;
    connect(calore[i].port, adattatore.heatPorts[i]);
  end for;
  annotation (experiment(StartTime=0, StopTime=120, Tolerance=1e-6, Interval=0.1));
end TestShipPipeTwoPhase;
