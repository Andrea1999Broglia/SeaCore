within SeaCoreTP.ThermalHydraulics.Examples;
model TestShipPipeHeated "Heated horizontal pipe with a power step: ShipFlow1DFV against Modelica.Fluid.Pipes.DynamicPipe (dual of SeaCore.ThermalHydraulics.Examples.TestPipeHeated)"
  extends Modelica.Icons.Example;
  import Modelica.Units.SI;
  parameter Integer n = 5 "Volumes";
  parameter SI.MassFlowRate m_flow = 10;
  parameter SI.Temperature T_in = 553.15;
  parameter SI.AbsolutePressure p_out = 15.5e6;
  parameter SI.Length L = 4;
  parameter SI.Diameter D = 0.1;
  model RiferimentoMSL "Modelica.Fluid DynamicPipe with its own system object (ThermoPower and MSL both name it system)"
    replaceable package Medium = Modelica.Media.Water.StandardWater;
    parameter Integer n;
    parameter SI.MassFlowRate m_flow;
    parameter SI.Temperature T_in;
    parameter SI.AbsolutePressure p_out;
    parameter SI.Length L;
    parameter SI.Diameter D;
    Modelica.Blocks.Interfaces.RealInput potenza "Total power [W]";
    inner Modelica.Fluid.System system(energyDynamics=Modelica.Fluid.Types.Dynamics.SteadyStateInitial,
      massDynamics=Modelica.Fluid.Types.Dynamics.SteadyStateInitial);
    Modelica.Fluid.Pipes.DynamicPipe rif(redeclare package Medium = Medium, nNodes=n, length=L, diameter=D,
      height_ab=0, use_HeatTransfer=true, p_a_start=p_out, T_start=T_in, m_flow_start=m_flow);
    Modelica.Fluid.Sources.MassFlowSource_T ingresso(redeclare package Medium = Medium, nPorts=1, m_flow=m_flow, T=T_in);
    Modelica.Fluid.Sources.Boundary_pT uscita(redeclare package Medium = Medium, nPorts=1, p=p_out, T=T_in);
    Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore[n];
    SI.Temperature T_out = rif.mediums[n].T "Outlet temperature";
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
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV tubo(r_a={0, 0, 0}, r_b={L, 0, 0}, tubo(N=n + 1, L=L,
    A=Modelica.Constants.pi*D^2/4, omega=Modelica.Constants.pi*D, Dhyd=D, wnom=m_flow,
    FFtype=ThermoPower.Choices.Flow1D.FFtypes.OpPoint, dpnom=1e4, rhonom=750, pstart=p_out,
    hstartin=1.2e6, hstartout=1.3e6)) "ThermoPower pipe with the ship's head (horizontal: zero head)";
  RiferimentoMSL rif(n=n, m_flow=m_flow, T_in=T_in, p_out=p_out, L=L, D=D) "MSL reference";
  ThermoPower.Water.SourceMassFlow ingresso1(w0=m_flow, p0=p_out, use_T=true, T=T_in);
  ThermoPower.Water.SinkPressure uscita1(p0=p_out);
  Modelica.Blocks.Sources.Step potenza(height=1e6, offset=1e6, startTime=10) "Total power [W]";
  SeaCoreTP.Interfaces.HeatPortsDHTVolumes adattatore(N=n);
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore1[n];
  SI.Temperature T_out = tubo.tubo.T[n + 1] "Outlet temperature (ShipFlow1DFV)";
  SI.Temperature T_out_rif = rif.T_out "Outlet temperature (DynamicPipe)";
  SI.Power Q_assorbito = tubo.tubo.w*(tubo.tubo.h[n + 1] - tubo.tubo.h[1]) "m*(h_out - h_in)";
equation
  connect(ingresso1.flange, tubo.infl);
  connect(tubo.outfl, uscita1.flange);
  connect(potenza.y, rif.potenza);
  connect(adattatore.DHT_port, tubo.wall);
  for i in 1:n loop
    calore1[i].Q_flow = potenza.y/n;
    connect(calore1[i].port, adattatore.heatPorts[i]);
  end for;
  annotation (experiment(StartTime=0, StopTime=40, Tolerance=1e-8, Interval=0.05));
end TestShipPipeHeated;
