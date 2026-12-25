within SeaCoreTP.ThermalHydraulics.Examples;
model TestShipPipeOnceThrough "Once-through helical tube (iPWR SG type) from liquid to superheated steam: ShipFlow1DFV2ph with the SeaCore and the ThermoPower heat transfer (dual of SeaCore.ThermalHydraulics.Examples.TestPipeOnceThrough)"
  extends Modelica.Icons.Example;
  import Modelica.Units.SI;
  import ThermoPower.Choices.Flow1D.FFtypes;
  import ThermoPower.Choices.Flow1D.HCtypes;
  package Medium = ThermoPower.Water.StandardWater;
  parameter Integer n = 40 "Volumes";
  parameter SI.MassFlowRate m_flow = 0.1 "Flow of one tube (G about 730 kg/m2s)";
  parameter SI.AbsolutePressure p = 5.8e6 "Outlet pressure (steam, IRIS type)";
  parameter SI.Temperature T_in = 497.15 "Feedwater at 224 degC";
  parameter SI.Length L = 32 "Tube length";
  parameter SI.Length H = 8 "Difference in elevation (upward flow)";
  parameter SI.Diameter D = 0.0132 "Inner diameter";
  parameter SI.Diameter D_spira = 1.0 "Coil diameter";
  parameter SI.HeatFlowRate Q_max = 190e3 "Final power";
  parameter Real x_dryout(unit="1") = 0.85 "Dryout quality";
  parameter SI.Length rugosita = 1e-5 "Wall roughness";
  final parameter Real Re_nom(unit="1") = m_flow/(Modelica.Constants.pi*D^2/4)*D
    /Medium.dynamicViscosity(Medium.setState_pT(p, T_in)) "Reynolds number of the feedwater";
  final parameter Real k_ito(unit="1") = SeaCore.ThermalHydraulics.Correlations.helicalFrictionFactor(Re_nom, D, D_spira)
    "Ito factor on the friction (Kfc of ThermoPower), as in SteamGenerator.HelicalSteamGenerator";
  final parameter SI.SpecificEnthalpy h_in = Medium.specificEnthalpy_pTX(p + 1e5, T_in, Medium.X_default);
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave;
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV2ph elicoidale(r_a={0, 0, 0}, r_b={0, 0, H}, tubo(N=n + 1, L=L,
    A=Modelica.Constants.pi*D^2/4, omega=Modelica.Constants.pi*D, Dhyd=D, wnom=m_flow, FFtype=FFtypes.Colebrook,
    e=rugosita/D, Kfc=k_ito, dpnom=1e5, HydraulicCapacitance=HCtypes.Upstream, pstart=p + 1e5, hstartin=h_in,
    hstartout=h_in + 1e3, redeclare model HeatTransfer = SeaCoreTP.ThermalHydraulics.HeatTransfer2phSeaCore(
      D_spira=D_spira, x_dryout=x_dryout))) "Helical, SeaCore correlations (Chen, Groeneveld, coil factor) and Ito";
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV2ph diritto(r_a={0, 0, 0}, r_b={0, 0, H}, tubo(N=n + 1, L=L,
    A=Modelica.Constants.pi*D^2/4, omega=Modelica.Constants.pi*D, Dhyd=D, wnom=m_flow, FFtype=FFtypes.Colebrook,
    e=rugosita/D, Kfc=1, dpnom=1e5, HydraulicCapacitance=HCtypes.Upstream, pstart=p + 1e5, hstartin=h_in,
    hstartout=h_in + 1e3, redeclare model HeatTransfer = SeaCoreTP.ThermalHydraulics.HeatTransfer2phSeaCore(
      D_spira=0, x_dryout=x_dryout))) "Same tube, straight (for the Ito factor)";
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV2ph thermopower(r_a={0, 0, 0}, r_b={0, 0, H}, tubo(N=n + 1, L=L,
    A=Modelica.Constants.pi*D^2/4, omega=Modelica.Constants.pi*D, Dhyd=D, wnom=m_flow, FFtype=FFtypes.Colebrook,
    e=rugosita/D, Kfc=k_ito, dpnom=1e5, HydraulicCapacitance=HCtypes.Upstream, pstart=p + 1e5, hstartin=h_in,
    hstartout=h_in + 1e3, redeclare model HeatTransfer = ThermoPower.Thermal.HeatTransferFV.HeatTransfer2phDB))
    "Helical, ThermoPower HeatTransfer2phDB (default of the SeaCoreTP SG module)";
  ThermoPower.Water.SourceMassFlow ingresso[3](each w0=m_flow, each p0=p + 1e5, each use_T=true, each T=T_in);
  ThermoPower.Water.SinkPressure uscita[3](each p0=p);
  Modelica.Blocks.Sources.Ramp potenza(height=Q_max, offset=0, startTime=20, duration=200) "Tube power: 0 -> Q_max";
  SeaCoreTP.Interfaces.HeatPortsDHTVolumes adattatore[3](each N=n);
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore[3, n];
  Modelica.Thermal.HeatTransfer.Components.HeatCapacitor parete[3, n](
    each C=7.9e3*500*Modelica.Constants.pi*(D + 0.002)*0.002*L/n, each T(start=T_in))
    "Wall (steel, 2 mm thick), as in the SeaCore bench: the wall temperature is a state";
  SI.PressureDifference dp_attrito = elicoidale.tubo.infl.p - elicoidale.tubo.outfl.p
    "Friction loss of the helical tube (the ThermoPower pipe has H = 0: the head is in series)";
  SI.PressureDifference dp_attrito_diritto = diritto.tubo.infl.p - diritto.tubo.outfl.p;
  SI.Temperature T_out = elicoidale.tubo.T[n + 1] "Outlet temperature, SeaCore correlations";
  SI.Temperature T_out_tp = thermopower.tubo.T[n + 1] "Outlet temperature, ThermoPower correlations";
  SI.Temperature T_parete[n] = {parete[1, i].T for i in 1:n} "Wall of the helical tube";
initial equation
  der(parete.T) = zeros(3, n) "wall at steady state with the fluid";
equation
  connect(ingresso[1].flange, elicoidale.infl);
  connect(ingresso[2].flange, diritto.infl);
  connect(ingresso[3].flange, thermopower.infl);
  connect(elicoidale.outfl, uscita[1].flange);
  connect(diritto.outfl, uscita[2].flange);
  connect(thermopower.outfl, uscita[3].flange);
  connect(adattatore[1].DHT_port, elicoidale.wall);
  connect(adattatore[2].DHT_port, diritto.wall);
  connect(adattatore[3].DHT_port, thermopower.wall);
  for k in 1:3 loop
    for i in 1:n loop
      calore[k, i].Q_flow = potenza.y/n;
      connect(calore[k, i].port, parete[k, i].port);
      connect(parete[k, i].port, adattatore[k].heatPorts[i]);
    end for;
  end for;
  annotation (experiment(StartTime=0, StopTime=400, Tolerance=1e-6, Interval=0.5));
end TestShipPipeOnceThrough;
