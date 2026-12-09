within SeaCore.ThermalHydraulics.Examples;
model TestPipeOnceThrough "Once-through helical tube (iPWR SG type): from liquid to superheated steam; Friedel friction, Chen and Groeneveld heat transfer"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  parameter Integer n = 40 "Nodes";
  parameter SI.MassFlowRate m_flow = 0.1 "Flow of one tube (G about 730 kg/m2s)";
  parameter SI.AbsolutePressure p = 5.8e6 "Outlet pressure (steam, IRIS type)";
  parameter SI.Temperature T_in = 497.15 "Feedwater at 224 °C";
  parameter SI.Length L = 32 "Tube length";
  parameter SI.Length H = 8 "Difference in elevation (upward flow)";
  parameter SI.Diameter D = 0.0132 "Inner diameter";
  parameter SI.Diameter D_spira = 1.0 "Coil diameter";
  parameter SI.HeatFlowRate Q_max = 190e3 "Final power (about 20 K of superheat)";
  parameter Real x_dryout(unit="1") = 0.85 "Dryout quality";

  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.ThermalHydraulics.Pipe tubo(redeclare package Medium = Medium, nNodi=n, r_a={0, 0, 0}, r_b={0, 0, H},
    L=L, A=Modelica.Constants.pi*D^2/4, D_h=D, D_spira=D_spira,
    attrito=SeaCore.ThermalHydraulics.Types.FrictionModel.Darcy, dp_nom=1e5, m_flow_nom=m_flow,
    scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.Bifase, x_dryout=x_dryout,
    m_flow_small=0.01*m_flow, p_a_start=p + 1e5, p_b_start=p, T_start=T_in, m_flow_start=m_flow)
    "Helical tube, with two-phase heat transfer (the wall temperature follows from the imposed flux)";
  SeaCore.ThermalHydraulics.Pipe diritto(redeclare package Medium = Medium, nNodi=n, r_a={0, 0, 0}, r_b={0, 0, H},
    L=L, A=Modelica.Constants.pi*D^2/4, D_h=D, D_spira=0,
    attrito=SeaCore.ThermalHydraulics.Types.FrictionModel.Darcy, dp_nom=1e5, m_flow_nom=m_flow,
    m_flow_small=0.01*m_flow, p_a_start=p + 1e5, p_b_start=p, T_start=T_in, m_flow_start=m_flow)
    "Same tube, straight (for the Ito factor)";

  Modelica.Fluid.Sources.MassFlowSource_T ingresso[2](redeclare each package Medium = Medium, each nPorts=1,
    each m_flow=m_flow, each T=T_in);
  Modelica.Fluid.Sources.Boundary_pT uscita(redeclare package Medium = Medium, nPorts=2, p=p, T=T_in);

  Modelica.Blocks.Sources.Ramp potenza(height=Q_max, offset=0, startTime=20, duration=200) "Tube power: 0 -> Q_max";
  Modelica.Blocks.Math.Gain perNodo(k=1/n);
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore[2, n];
  Modelica.Thermal.HeatTransfer.Components.HeatCapacitor parete[n](
    each C=7.9e3*500*Modelica.Constants.pi*(D + 0.002)*0.002*L/n, each T(start=T_in))
    "Wall of the helical tube (steel, 2 mm thick): the wall temperature is a state";

  SI.PressureDifference dp_attrito = sum(tubo.dp_attrito) "Friction loss of the helical tube";
  SI.PressureDifference dp_attrito_diritto = sum(diritto.dp_attrito) "Friction loss of the straight tube";
  Real x_out(unit="1") = tubo.x[n] "Equilibrium quality at the outlet";
  SI.Temperature T_out = tubo.medium[n].T "Outlet temperature";
  SI.HeatFlux q[n] = tubo.Q_flow/(tubo.A_scambio/n) "Wall heat flux";
  SI.SpecificEnthalpy h_lv[n] = {Medium.dewEnthalpy(tubo.sat[i]) - Medium.bubbleEnthalpy(tubo.sat[i]) for i in 1:n}
    "Latent heat";
  SI.TemperatureDifference dT_parete[n] = tubo.heatPorts.T - tubo.sat.Tsat "Wall superheat";
  SI.TemperatureDifference dT_thom[n] = {0.022*sqrt(max(q[i], 0))*exp(-tubo.medium[i].p/8.7e6) for i in 1:n}
    "Thom wall superheat (fully developed nucleate boiling), for comparison";
  SI.CoefficientOfHeatTransfer alpha_GW[n] = {
    Modelica.Fluid.Dissipation.HeatTransfer.StraightPipe.kc_twoPhaseOverall_KC(
      Modelica.Fluid.Dissipation.HeatTransfer.StraightPipe.kc_twoPhaseOverall_KC_IN_con(
        target=Modelica.Fluid.Dissipation.Utilities.Types.TwoPhaseHeatTransferTarget.BoilVer,
        A_cross=tubo.A, perimeter=Modelica.Constants.pi*D, MM=18.015, p_crit=22.064e6),
      Modelica.Fluid.Dissipation.HeatTransfer.StraightPipe.kc_twoPhaseOverall_KC_IN_var(
        cp_l=tubo.cp_l[i], lambda_l=tubo.k_l[i], rho_g=tubo.d_v[i], rho_l=tubo.d_l[i], eta_g=tubo.mu_v[i],
        eta_l=tubo.mu_l[i], pressure=tubo.medium[i].p,
        dh_lg=Medium.dewEnthalpy(tubo.sat[i]) - Medium.bubbleEnthalpy(tubo.sat[i]),
        m_flow=m_flow, qdot_A=max(q[i], 1), x_flow=min(max(tubo.x[i], 0), 1))) for i in 1:n}
    "Gungor-Winterton coefficient (MSL) at the same heat flux, for comparison with Chen";

initial equation
  der(parete.T) = zeros(n) "wall at steady state with the fluid";

equation
  connect(ingresso[1].ports[1], tubo.port_a);
  connect(ingresso[2].ports[1], diritto.port_a);
  connect(tubo.port_b, uscita.ports[1]);
  connect(diritto.port_b, uscita.ports[2]);
  connect(potenza.y, perNodo.u);
  for i in 1:n loop
    connect(perNodo.y, calore[1, i].Q_flow);
    connect(perNodo.y, calore[2, i].Q_flow);
    connect(calore[1, i].port, parete[i].port);
    connect(parete[i].port, tubo.heatPorts[i]);
    connect(calore[2, i].port, diritto.heatPorts[i]);
  end for;

  annotation (experiment(StartTime=0, StopTime=400, Tolerance=1e-6, Interval=0.5));
end TestPipeOnceThrough;
