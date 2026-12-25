within SeaCoreTP.SteamGenerator;
model HelicalSteamGenerator
  "Once-through helical-tube SG module on ThermoPower: Flow1DFV2ph tubes with the ship head, MetalTubeFV wall, ThermoPower correlations"
  extends SeaCore.SteamGenerator.Interfaces.OnceThroughModule;
  import Modelica.Units.SI;
  import ThermoPower.Choices.Flow1D.FFtypes;
  import ThermoPower.Choices.Flow1D.HCtypes;
  outer ThermoPower.System system
    annotation (Placement(transformation(extent={{-93,77},{-77,93}})));
  parameter ThermoPower.Choices.Init.Options inizializzazione = system.initOpt
    "Initialisation of tubes and wall (ThermoPower options)";
  parameter SI.Length rugosita = 1.5e-6 "Absolute roughness of the tubes (drawn tube, A-TP-SG-01)";
  parameter Boolean attritoElicoidale = false
    "true: Colebrook multiplied by the Ito coil factor at the nominal liquid Reynolds number (SeaCore correlations)"
    annotation (Evaluate=true);
  replaceable model ScambioTubi = ThermoPower.Thermal.HeatTransferFV.HeatTransfer2phDB
    constrainedby ThermoPower.Thermal.BaseClasses.DistributedHeatTransferFV
    "Heat transfer in the tubes: ThermoPower HeatTransfer2phDB (default) or SeaCore correlations" annotation (choicesAllMatching=true);
  final parameter SI.Diameter D_i = d.D_i "Inner diameter";
  final parameter Real Re_nom(unit="1") = d.m_vapore/d.A_tubi*D_i
    /Medium.dynamicViscosity(Medium.setState_pT(d.p_vapore, d.T_alimento)) "Reynolds number of the feedwater at the nominal flow";
  final parameter Real k_attrito(unit="1") = if attritoElicoidale then
    SeaCore.ThermalHydraulics.Correlations.helicalFrictionFactor(Re_nom, D_i, d.D_spira) else 1
    "Friction correction (Kfc of ThermoPower)";
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV2ph tubi(redeclare package Medium = Medium, r_a=r_ingresso, r_b=r_uscita,
    tubo(N=n + 1, Nt=d.N_tubi, L=d.L_tubo, A=Modelica.Constants.pi*D_i^2/4, omega=Modelica.Constants.pi*D_i,
      Dhyd=D_i, wnom=d.m_vapore, FFtype=FFtypes.Colebrook, e=rugosita/D_i, Kfc=k_attrito, dpnom=1e5,
      HydraulicCapacitance=HCtypes.Upstream, pstart=p_start + 3e5,
      hstart=cat(1, {Medium.specificEnthalpy_pTX(p_start, d.T_alimento, Medium.X_default)}, h_start_tubi),
      initOpt=inizializzazione, redeclare model HeatTransfer = ScambioTubi))
    "Helical tubes: N_tubi in parallel, one mean tube, n volumes"
    annotation (Placement(transformation(extent={{-60,-22},{60,22}}, rotation=90, origin={30,0})));
  ThermoPower.Thermal.MetalTubeFV parete(Nw=n, Nt=d.N_tubi, L=d.L_tubo, rint=D_i/2, rext=D_i/2 + d.s_tubo,
    rhomcm=d.rho_tubo*d.c_tubo, lambda=d.lambda_tubo, WallRes=true, Tvolstart=T_parete_start_nodi,
    initOpt=inizializzazione) "Inconel 690 tube wall"
    annotation (Placement(transformation(extent={{-40,26},{40,-26}}, rotation=90, origin={-28,0})));
  SeaCoreTP.Interfaces.HeatPortsDHTVolumes adattatore(N=n) "Primary heat ports to the outer surface of the wall"
    annotation (Placement(transformation(extent={{-20,-10},{20,10}}, rotation=90, origin={-72,0})));
equation
  Q_secondario = tubi.tubo.Q;
  T_vapore = tubi.tubo.T[n + 1];
  surriscaldamento = tubi.tubo.T[n + 1] - tubi.tubo.Ts;
  x_uscita = (tubi.tubo.h[n + 1] - tubi.tubo.hl)/(tubi.tubo.hv - tubi.tubo.hl);
  M_secondario = tubi.tubo.Mtot;
  U_secondario = sum(tubi.rhobar[j]*tubi.tubo.A*tubi.tubo.l*(tubi.tubo.h[j + 1] - tubi.tubo.p/tubi.rhobar[j])
    for j in 1:n)*d.N_tubi;
  m_vapore_uscita = -port_vapore.m_flow;
  h_vapore_uscita = tubi.tubo.h[n + 1];
  connect(heatPorts_primario, adattatore.heatPorts)
    annotation (Line(points={{-100,0},{-77,0}}, color={191,0,0}, thickness=0.5));
  connect(adattatore.DHT_port, parete.ext)
    annotation (Line(points={{-67,-0},{-36.06,0}}, color={255,127,0}, thickness=0.25));
  connect(parete.int, tubi.wall)
    annotation (Line(points={{-20.2,-0},{19,0}}, color={255,127,0}, thickness=0.25));
  connect(port_alimento, tubi.infl)
    annotation (Line(points={{0,-100},{0,-80},{30,-80},{30,-60}}, color={0,127,255}, thickness=0.5));
  connect(tubi.outfl, port_vapore)
    annotation (Line(points={{30,60},{30,80},{0,80},{0,100}}, color={0,127,255}, thickness=0.5));
  annotation (Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}})),
    Documentation(info="<html>
<p>Phase F4 of SeaCoreTP (MT-12…MT-15): the once-through module of SeaCore (<code>SeaCore.SteamGenerator.HelicalSteamGenerator</code>,
same interface <code>OnceThroughModule</code> and data) built from ThermoPower components:</p>
<ul>
<li>tubes: <code>ShipFlow1DFV2ph</code>, i.e. ThermoPower <code>Flow1DFV2ph</code> unchanged with the ship static head in series;
<code>N_tubi</code> tubes in parallel (<code>Nt</code>), n volumes, pressure state at the inlet (<code>Upstream</code>), Colebrook
friction (homogeneous in two phase, <code>f_colebrook_2ph</code>) with roughness <code>rugosita</code>;</li>
<li>heat transfer in the tubes: replaceable; by default ThermoPower <code>HeatTransfer2phDB</code> (Dittus-Boelter in single phase,
constant 20 kW/m&sup2;K in two phase); <code>HelicalSteamGeneratorSC</code> plugs in the SeaCore correlations
(<code>HeatTransfer2phSeaCore</code>) and the Ito factor on the friction;</li>
<li>wall: ThermoPower <code>MetalTubeFV</code> in Inconel 690 with the conduction resistance (<code>WallRes</code>), cylindrical
geometry; the primary heat ports reach its outer surface through <code>HeatPortsDHTVolumes</code>.</li>
</ul>
<p>Node i of <code>heatPorts_primario</code> is wall volume i, from the bottom (feedwater) upwards, as in SeaCore.
<code>h_start_tubi</code> gives the enthalpy of the n volume states (nodes 2…n+1 of the ThermoPower tube).
<code>U_secondario</code> is computed from the average densities of the volumes and the volume enthalpies (diagnostic).</p>
</html>"));
end HelicalSteamGenerator;
