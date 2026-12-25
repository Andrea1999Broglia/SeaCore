within SeaCoreTP.ThermalHydraulics.Examples;
model TestHeatExchanger "Counter-flow water-water exchanger of ThermoPower (Flow1DFV, MetalTubeFV, CounterCurrentFV, Dittus-Boelter): steady state and step of the hot flow (dual of SeaCore.ThermalHydraulics.Examples.TestHeatExchanger)"
  extends Modelica.Icons.Example;
  import Modelica.Units.SI;
  import ThermoPower.Choices.Flow1D.FFtypes;
  parameter Integer n = 20 "Volumes";
  parameter SI.MassFlowRate m1 = 50 "Flow of the hot side";
  parameter SI.MassFlowRate m2 = 50 "Flow of the cold side";
  parameter SI.Temperature T1_in = 583.15 "Hot inlet (310 degC, 15.5 MPa)";
  parameter SI.Temperature T2_in = 473.15 "Cold inlet (200 degC, 7 MPa)";
  parameter SI.Length L = 10;
  parameter SI.Length omega1 = 4*0.02/0.015 "Wetted perimeter of the hot side (as SeaCore: A1 = 0.02, D_h1 = 0.015)";
  parameter SI.Length omega2 = 4*0.03/0.02 "Wetted perimeter of the cold side (A2 = 0.03, D_h2 = 0.02)";
  parameter SI.Length s_parete = 1.5e-3 "Wall thickness";
  parameter SI.ThermalConductivity lambda_parete = 16;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  ThermoPower.Water.Flow1DFV caldo(N=n + 1, L=L, A=0.02, omega=omega1, Dhyd=0.015, wnom=m1, FFtype=FFtypes.OpPoint,
    dpnom=1e5, rhonom=700, pstart=15.5e6, hstartin=1.4e6, hstartout=1.0e6,
    redeclare model HeatTransfer = ThermoPower.Thermal.HeatTransferFV.DittusBoelter(heating=false)) "Hot side";
  ThermoPower.Water.Flow1DFV freddo(N=n + 1, L=L, A=0.03, omega=omega2, Dhyd=0.02, wnom=m2, FFtype=FFtypes.OpPoint,
    dpnom=1e5, rhonom=850, pstart=7e6, hstartin=0.86e6, hstartout=1.2e6,
    redeclare model HeatTransfer = ThermoPower.Thermal.HeatTransferFV.DittusBoelter(heating=true)) "Cold side";
  ThermoPower.Thermal.MetalTubeFV parete(Nw=n, L=L, rint=omega1/(2*Modelica.Constants.pi),
    rext=omega1/(2*Modelica.Constants.pi) + s_parete, rhomcm=7.9e3*500, lambda=lambda_parete, Tstartbar=530)
    "Wall: one cylinder with the perimeter of the hot side, 1.5 mm thick";
  ThermoPower.Thermal.CounterCurrentFV controcorrente(Nw=n);
  ThermoPower.Water.SourceMassFlow sorgenteCaldo(w0=m1, p0=15.5e6, use_T=true, T=T1_in, use_in_w0=true);
  ThermoPower.Water.SinkPressure uscitaCaldo(p0=15.5e6);
  ThermoPower.Water.SourceMassFlow sorgenteFreddo(w0=m2, p0=7e6, use_T=true, T=T2_in);
  ThermoPower.Water.SinkPressure uscitaFreddo(p0=7e6);
  Modelica.Blocks.Sources.Step portataCalda(height=-0.3*m1, offset=m1, startTime=50) "Step of -30 % at 50 s";
  SI.HeatFlowRate Q1 = caldo.w*(caldo.h[1] - caldo.h[n + 1]) "Power given by the hot side";
  SI.HeatFlowRate Q2 = freddo.w*(freddo.h[n + 1] - freddo.h[1]) "Power received by the cold side";
equation
  connect(sorgenteCaldo.flange, caldo.infl);
  connect(caldo.outfl, uscitaCaldo.flange);
  connect(sorgenteFreddo.flange, freddo.infl);
  connect(freddo.outfl, uscitaFreddo.flange);
  connect(portataCalda.y, sorgenteCaldo.in_w0);
  connect(caldo.wall, parete.int);
  connect(parete.ext, controcorrente.side1);
  connect(controcorrente.side2, freddo.wall);
  annotation (experiment(StartTime=0, StopTime=150, Tolerance=1e-7, Interval=0.1));
end TestHeatExchanger;
