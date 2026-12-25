within SeaCoreTP.Reactor;
model Core "PWR core: TANDEM fuel, kinetics and channel (unchanged) with the ship's static head and the features of the SeaCore core"
  import Modelica.Units.SI;
  import Modelica.Constants.pi;
  import ThermoPower.Choices.Init.Options;
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Coolant medium";
  outer ThermoPower.System system "ThermoPower system object (initialisation option)"
    annotation (Placement(transformation(extent={{-209,171},{-191,189}})));

  // SeaCore data (the same records as SeaCore.Reactor.Core)
  parameter SeaCore.Reactor.Data.Core dn = SeaCore.Reactor.Data.Core() "Core: power, flow, geometry"
    annotation (choicesAllMatching=true);
  parameter SeaCore.Reactor.Data.Kinetics dcin = SeaCore.Reactor.Data.U235_6groups() "Kinetics"
    annotation (choicesAllMatching=true);
  parameter SeaCore.Reactor.Data.Decay ddec = SeaCore.Reactor.Data.ANS73_11groups() "Decay heat"
    annotation (choicesAllMatching=true);
  parameter SeaCore.Reactor.Data.Xenon dxe = SeaCore.Reactor.Data.Xenon() "Xenon (and nu, flux)";
  parameter SeaCore.Reactor.Data.Feedbacks dfb = SeaCore.Reactor.Data.Feedbacks() "Feedback";
  parameter SeaCore.Reactor.Data.Rods dbarre = SeaCore.Reactor.Data.Rods() "Rods";
  parameter SeaCore.Reactor.Data.Samarium dsm = SeaCore.Reactor.Data.Samarium() "Samarium";

  // Fuel rods (TANDEM model; geometry A-TP-COR-03)
  parameter Integer Nax = 10 "Axial nodes (fuel and coolant volumes)" annotation (Dialog(group="Fuel rods"));
  parameter Integer Nrad = 5 "Radial nodes in the pellet" annotation (Dialog(group="Fuel rods"));
  parameter SI.Length pitch = 0.012598 "Rod pitch (TANDEM E-SMR, 17x17)" annotation (Dialog(group="Fuel rods"));
  parameter SI.Length Rf = 4.05765e-3 "Pellet radius (TANDEM E-SMR)" annotation (Dialog(group="Fuel rods"));
  parameter SI.Length Rci = 4.1402e-3 "Cladding inner radius (TANDEM E-SMR)" annotation (Dialog(group="Fuel rods"));
  parameter SI.Length Rco = 4.7498e-3 "Cladding outer radius (TANDEM E-SMR)" annotation (Dialog(group="Fuel rods"));
  parameter Integer Nch = integer(dn.A_passaggio/(pitch^2 - pi*Rco^2) + 0.5)
    "Coolant channels: the flow area of the SeaCore core" annotation (Dialog(group="Fuel rods"));
  parameter Integer Nbarrette = Nch "Fuel rods (one per channel)" annotation (Dialog(group="Fuel rods"));
  parameter SI.Length Ha = dn.H_attiva "Active height" annotation (Dialog(group="Fuel rods"));
  parameter SI.Length He = dn.H_attiva + 2*dn.delta_estrapolazione "Extrapolated height of the cosine"
    annotation (Dialog(group="Fuel rods"));
  parameter SI.Length L_canale = Ha "Length of the coolant channel" annotation (Dialog(group="Fuel rods"));
  parameter Boolean potenzaUniforme = false "true: uniform axial power (TANDEM default); false: cosine over He"
    annotation (Dialog(group="Fuel rods"));
  replaceable model FuelMaterial = TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.MaterialProperties.StandardFuel_ESMR
    constrainedby TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.MaterialProperties.MaterialProperties "Fuel";
  replaceable model GapMaterial = TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.MaterialProperties.Helium
    constrainedby TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.MaterialProperties.MaterialProperties "Gap";
  replaceable model CladdingMaterial = TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.MaterialProperties.ZircaloyM5_ESMR
    constrainedby TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.MaterialProperties.MaterialProperties "Cladding";

  // Neutronics of TANDEM with the SeaCore data (A-TP-NEU-01, -03)
  parameter SI.ReactionEnergy wF = 202.509e6*1.60218e-19 "Energy per fission (TANDEM)" annotation (Dialog(group="Neutronics"));
  final parameter SI.Volume Vfuel = Nbarrette*Ha*pi*Rf^2 "Fuel volume";
  parameter SI.MacroscopicCrossSection SigmaF = dn.P_nom/(dxe.phi_nom*Vfuel*wF)
    "Fission cross section of the fuel: the nominal flux of TANDEM equals dxe.phi_nom" annotation (Dialog(group="Neutronics"));
  final parameter Real N_nom = dn.P_nom*dcin.Lambda*dxe.nu/wF/Vfuel "TANDEM neutron density at nominal power";

  // Options, as SeaCore.Reactor.Core
  parameter Real n_start(unit="1") = 1 "Initial relative power (steady state)";
  parameter Real z_barre_start(unit="1") = 0.5 "Initial rod withdrawal";
  parameter Boolean xeno = true "Xenon in the reactivity (false only for comparisons with xenon-free benches)";
  parameter Boolean xenoEquilibrio = true "true: xenon in equilibrium with n_start; false: clean core";
  parameter Boolean xenoQuasiStatico = false "true: xenon always in equilibrium with the current power (maps)";
  parameter Boolean samario = false "true: Pm-149 / Sm-149 chain in the reactivity";
  parameter Real S_neutroni(unit="1/s") = 0
    "Normalised neutron source (SeaCore PointKinetics S, A-NEU-09, L-03): with the reactor shut down n stays at about
    S Lambda/(-rho) instead of decaying without limit; 0 = no source (TANDEM default). Given to the TANDEM kinetics as
    use_Source with S_ext = S_neutroni N_nom"
    annotation (Evaluate=true);
  parameter Boolean caloreDecadimento = true
    "true: thermal power = prompt fission + decay heat (SeaCore DecayHeat); false: fission power only (TANDEM)";
  parameter Real f_moderatore(unit="1") = dn.f_moderatore "Fraction of the power deposited directly in the coolant";
  parameter Boolean curvaBarreTANDEM = true
    "true: rod worth with the TANDEM calibration form A sin(B z + C) + D; false: SeaCore S-curve";
  parameter Boolean usaReattivitaEsterna = false "true: input rho_esterna_pcm added to the reactivity (benches)";
  parameter Boolean pressioneInizialeLibera = true
    "true (TANDEM): no initial equation on the channel pressure, right when the outlet pressure is imposed; false when the
    channel pressure is a free state (e.g. in a closed primary)";
  parameter Real n_max(unit="1") = 1.18 "Overpower threshold" annotation (Dialog(group="Protections"));
  parameter SI.Temperature T_uscita_max = 603.15 "High outlet temperature threshold" annotation (Dialog(group="Protections"));
  parameter Real portata_min(unit="1") = 0.85 "Low relative flow threshold" annotation (Dialog(group="Protections"));
  parameter Real rho_bias_pcm(unit="1", fixed=false)
    "Balancing reactivity in pcm (computed at initialization: the core starts critical)";

  // Interfaces
  ThermoPower.Water.FlangeA port_a(redeclare package Medium = Medium) "Coolant inlet (bottom)"
    annotation (Placement(transformation(extent={{140,-210},{160,-190}}), iconTransformation(extent={{-10,-110},{10,-90}})));
  ThermoPower.Water.FlangeB port_b(redeclare package Medium = Medium) "Coolant outlet (top)"
    annotation (Placement(transformation(extent={{140,190},{160,210}}), iconTransformation(extent={{-10,90},{10,110}})));
  Modelica.Blocks.Interfaces.RealInput z_cmd(unit="1") "Commanded rod withdrawal (0..1)"
    annotation (Placement(transformation(extent={{-240,-100},{-220,-80}}), iconTransformation(extent={{-120,50},{-100,70}})));
  Modelica.Blocks.Interfaces.BooleanInput scram_manuale "Manual scram"
    annotation (Placement(transformation(extent={{-240,-160},{-220,-140}}), iconTransformation(extent={{-120,-30},{-100,-10}})));
  Modelica.Blocks.Interfaces.RealInput rho_esterna_pcm if usaReattivitaEsterna "External reactivity [pcm]"
    annotation (Placement(transformation(extent={{-240,50},{-220,70}}), iconTransformation(extent={{-120,10},{-100,30}})));
  Modelica.Blocks.Interfaces.RealOutput P_termica(unit="W") "Total thermal power"
    annotation (Placement(transformation(extent={{220,40},{240,60}}), iconTransformation(extent={{100,-10},{120,10}})));

  // TANDEM components, unchanged
  TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.BaseClasses.Fuel combustibile(
    Nax=Nax, Nf=Nrad, Nr=Nbarrette, H=Ha, He=He, Rf=Rf, Rci=Rci, Rco=Rco,
    redeclare model FuelProperties = FuelMaterial, redeclare model GapProperties = GapMaterial,
    redeclare model CladdingProperties = CladdingMaterial, UniformPower=potenzaUniforme, steadyState=true,
    Tf_start=fill(900, Nax, Nrad), Tc_start=fill(600, Nax)) "TANDEM fuel rods"
    annotation (Placement(transformation(extent={{86,-46},{34,6}})));
  TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.BaseClasses.NeutronicKinetics cinetica(
    KP=TANDEM.SMR.NSSS.NSSS_ThermoPower.Data.Core.Neutronics.KineticParameters(NPG=dcin.nGruppi,
      lambda=dcin.lambda, beta=dcin.beta*dcin.a, Beta=dcin.beta, LAMBDA=dcin.Lambda),
    P0=n_start*dn.P_nom, Vfuel=Vfuel, wF=wF, nu=dxe.nu, SigmaF=SigmaF, Nstart=n_start*N_nom, use_Source=S_neutroni > 0,
    dynamicPromptNeutrons=true, initOpt=Options.fixedState,
    T0_Doppler_ext=dfb.Tf_rif, T0_Coolant_ext=dfb.Tm_rif,
    alfa_D=if dfb.dopplerRadice then 0 else dfb.alpha_D*1e5, alfa_C=dfb.alpha_M*1e5, Rho0=0,
    ReactivityInsertion=TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.Utilities.ReactivityInsertion.Reactivity,
    alfa_H=0, h_0=0, A_CR=0, B_CR=0, C_CR=0, D_CR=0,
    XenonFeedback=xeno and not xenoQuasiStatico, gammaI=dxe.gamma_I, lambdaI=dxe.lambda_I,
    gammaXe=dxe.gamma_X, lambdaXe=dxe.lambda_X, sigmaXe=dxe.sigma_X,
    Nstart_I=if xenoEquilibrio then SigmaF*phi0*n_start*dxe.gamma_I/dxe.lambda_I else 0,
    Nstart_Xe=if xenoEquilibrio then SigmaF*phi0*n_start*(dxe.gamma_I + dxe.gamma_X)/(dxe.lambda_X + dxe.sigma_X*phi0*n_start) else 0)
    "TANDEM point kinetics with Doppler, coolant and xenon feedback; extra reactivity through CRin [pcm]"
    annotation (Placement(transformation(extent={{88,87},{32,143}})));
  Components.CoolantChannel canale(redeclare package Medium = Medium, r_a=dn.r_ingresso, r_b=dn.r_uscita,
    tubo(N=Nax + 1, Nt=Nch, L=L_canale, A=pitch^2 - pi*Rco^2, Dhyd=2*Rco*(4/pi*(pitch/2/Rco)^2 - 1),
      omega=4*(pitch^2 - pi*Rco^2)/(2*Rco*(4/pi*(pitch/2/Rco)^2 - 1)), wnom=dn.m_flow_nom,
      FFtype=ThermoPower.Choices.Flow1D.FFtypes.OpPoint, dpnom=dn.dp_nom, rhonom=rhonom,
      redeclare model HeatTransfer = ThermoPower.Thermal.HeatTransferFV.DittusBoelter,
      FluidPhaseStart=ThermoPower.Choices.FluidPhase.FluidPhases.Liquid, pstart=dn.p_nom,
      hstartin=h_ingresso_start, hstartout=h_uscita_start, hstart=linspace(h_ingresso_start, h_uscita_start, Nax + 1),
      noInitialPressure=pressioneInizialeLibera, fixedMassFlowSimplified=true))
    "TANDEM coolant channel with the ship's static head"
    annotation (Placement(transformation(extent={{-60,-20},{60,20}}, rotation=90, origin={150,0})));

  // Compatibility and SeaCore features
  Components.FuelPower potenza "Fuel power = (1 - f_moderatore) x thermal power"
    annotation (Placement(transformation(extent={{48,38},{72,62}})));
  SeaCoreTP.Interfaces.HeatPortsDHTVolumes adattatoreDiretto(N=Nax)
    annotation (Placement(transformation(extent={{-14,-14},{14,14}}, rotation=90, origin={100,-100})));
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow riscaldamentoDiretto[Nax]
    "Power deposited directly in the coolant (A-COR-03)"
    annotation (Placement(transformation(extent={{38,-112},{62,-88}})));
  SeaCore.Reactor.Components.DecayHeat decadimento(dati=ddec, n_start=n_start)
    annotation (Placement(transformation(extent={{-25,35},{5,65}})));
  SeaCore.Reactor.Components.SamariumPromethium samarioPromezio(dati=dsm, dxe=dxe, n_start=n_start) if samario
    annotation (Placement(transformation(extent={{-50,115},{-80,145}})));
  Modelica.Blocks.Sources.Constant sorgente(k=S_neutroni*N_nom) if S_neutroni > 0
    "Neutron source in TANDEM units (neutron density per second)"
    annotation (Placement(transformation(extent={{120,109.8},{104,125.8}})));
  SeaCore.Reactor.Components.ControlRods barre(dati=dbarre, z_start=z_barre_start)
    annotation (Placement(transformation(extent={{-157,-107},{-123,-73}})));
  SeaCore.Reactor.Components.ScramLogic protezioni(n_max=n_max, T_uscita_max=T_uscita_max, portata_min=portata_min)
    annotation (Placement(transformation(extent={{-157,-167},{-123,-133}})));
  Modelica.Blocks.Sources.RealExpression segnale_n(y=n) "Relative fission power, as a signal"
    annotation (Placement(transformation(extent={{-1,121},{-29,139}})));

  // Output and diagnostic quantities (SeaCore names)
  Real n(unit="1") = potenza.P_fissione/dn.P_nom "Relative fission power";
  Real rho_totale(unit="1") = cinetica.Rho "Total reactivity";
  SI.Temperature T_ingresso = canale.tubo.T[1] "Inlet temperature";
  SI.Temperature T_uscita = canale.tubo.T[Nax + 1] "Outlet temperature";
  SI.Temperature T_moderatore = cinetica.coolant.T "Mean moderator temperature (TANDEM: mean of the nodes)";
  SI.Temperature T_combustibile = combustibile.fission.T_Doppler "Effective fuel temperature (TANDEM: Rowlands)";
  Real portata_rel(unit="1") = canale.tubo.w*Nch/dn.m_flow_nom "Relative flow";
  Real rho_barre_pcm(unit="1") = if curvaBarreTANDEM then A_CR*sin(B_CR*barre.z + C_CR) + D_CR else barre.rho*1e5
    "Rod reactivity [pcm] (all rods inserted = 0)";
  Real rhoXe_qs_pcm(unit="1") = if xeno and xenoQuasiStatico then -dxe.sigma_X/dxe.nu/SigmaF*
    SigmaF*phi*(dxe.gamma_I + dxe.gamma_X)/(dxe.lambda_X + dxe.sigma_X*phi)*1e5 else 0
    "Quasi-static xenon [pcm], TANDEM formula with the equilibrium density at the current flux";
  Real rhoD_radice_pcm(unit="1") = if dfb.dopplerRadice then 2*dfb.alpha_D*sqrt(T_Doppler_rif)*
    (sqrt(max(T_combustibile, 1)) - sqrt(T_Doppler_rif))*1e5 else 0 "Doppler in sqrt(T) [pcm] (TANDEM: linear)";
  Real rho_Sm_pcm(unit="1") = rho_Sm*1e5 "Samarium reactivity [pcm]";
  Real phi(unit="1/(m2.s)") = phi0*max(n, 0) "Neutron flux in the fuel (TANDEM definition)";
protected
  final parameter Real phi0(unit="1/(m2.s)") = dn.P_nom/SigmaF/Vfuel/wF "Nominal flux (TANDEM definition)";
  // TANDEM computes the xenon flux as phi = phi0*N/Nstart with its protected phi0 = P0/(SigmaF*Vfuel*wF), i.e. the flux at
  // P0: Nstart is n_start*N_nom, so the kinetics gets P0 = n_start*P_nom (P0 sets only phi0 and the start value of P);
  // with P0 = P_nom the xenon of a core started below full power saw the nominal flux (MT-T2)
  final parameter Real A_CR = -dbarre.W_tot/2*1e5 "TANDEM calibration form, total worth W_tot over the stroke";
  final parameter Real B_CR = pi;
  final parameter Real C_CR = pi/2;
  final parameter Real D_CR = dbarre.W_tot/2*1e5;
  final parameter SI.Density rhonom = Medium.density_pT(dn.p_nom, dn.T_ingresso_nom) "Nominal inlet density";
  final parameter SI.SpecificEnthalpy h_ingresso_start = Medium.specificEnthalpy_pT(dn.p_nom, dn.T_ingresso_nom);
  final parameter SI.SpecificEnthalpy h_uscita_start = Medium.specificEnthalpy_pT(dn.p_nom, dn.T_uscita_nom);
  final parameter SI.Length z[Nax] = linspace(-Ha/2, Ha/2, Nax) "Node positions of the TANDEM fuel";
  final parameter Real forma[Nax] = if potenzaUniforme then fill(1/Nax, Nax) else cos(pi*z/He)/sum(cos(pi*z/He))
    "Axial power shape of the TANDEM fuel";
  parameter SI.Temperature T_Doppler_rif(fixed=false) "Reference of the sqrt(T) Doppler: initial temperature";
  Modelica.Blocks.Interfaces.RealInput rho_Sm(unit="1") "Samarium reactivity (0 if samario = false)"
    annotation (Placement(transformation(extent={{-5,-5},{5,5}}, rotation=180, origin={-115,130})));
  Modelica.Blocks.Interfaces.RealInput rho_est(unit="1") "External reactivity [pcm] (0 if not used)"
    annotation (Placement(transformation(extent={{-120,55},{-110,65}})));
initial equation
  T_Doppler_rif = T_combustibile;
  rho_barre_pcm + rho_Sm_pcm + rhoXe_qs_pcm + rhoD_radice_pcm + rho_est + rho_bias_pcm = 0;
equation
  connect(sorgente.y, cinetica.S_ext)
    annotation (Line(points={{103.2,117.8},{85.2,117.8}}, color={0,0,127}, thickness=0.25));
  // Reactivity added to the TANDEM kinetics through its reactivity input (pcm)
  cinetica.CRin = rho_barre_pcm + rho_Sm_pcm + rhoXe_qs_pcm + rhoD_radice_pcm + rho_est + rho_bias_pcm;
  connect(segnale_n.y, samarioPromezio.n)
    annotation (Line(points={{-30.4,130},{-48.5,130}}, color={0,0,127}, thickness=0.25));
  connect(samarioPromezio.rho_Sm, rho_Sm)
    annotation (Line(points={{-81.5,130},{-115,130}}, color={0,0,127}, thickness=0.25));
  if not samario then
    rho_Sm = 0;
  end if;
  connect(rho_esterna_pcm, rho_est)
    annotation (Line(points={{-230,60},{-115,60}}, color={0,0,127}, thickness=0.25));
  if not usaReattivitaEsterna then
    rho_est = 0;
  end if;
  // Power: fission (TANDEM kinetics), decay heat (SeaCore), direct heating of the coolant
  connect(cinetica.fuel, potenza.cinetica)
    annotation (Line(points={{60,89.8},{60,62}}, color={0,0,127}, thickness=0.25));
  connect(potenza.combustibile, combustibile.fission)
    annotation (Line(points={{60,38},{60,10.68}}, color={0,0,127}, thickness=0.25));
  decadimento.n = n;
  P_termica = if caloreDecadimento then dn.P_nom*decadimento.q else potenza.P_fissione;
  potenza.P_combustibile = (1 - f_moderatore)*P_termica;
  for i in 1:Nax loop
    riscaldamentoDiretto[i].Q_flow = f_moderatore*forma[i]*P_termica;
  end for;
  connect(riscaldamentoDiretto.port, adattatoreDiretto.heatPorts)
    annotation (Line(points={{62,-100},{93,-100}}, color={191,0,0}, thickness=0.5));
  // Thermal coupling and moderator feedback
  connect(combustibile.coolant, canale.wall)
    annotation (Line(points={{90.94,-20},{115,-20},{115,0},{140,0}}, color={255,127,0}, thickness=0.25));
  connect(adattatoreDiretto.DHT_port, canale.wall)
    annotation (Line(points={{107,-100},{125,-100},{125,0},{140,0}}, color={255,127,0}, thickness=0.25));
  connect(canale.coolant, cinetica.coolant)
    annotation (Line(points={{160,36},{180,36},{180,89.8},{85.2,89.8}}, color={0,0,127}, thickness=0.25));
  // Rods and protections (SeaCore)
  connect(z_cmd, barre.z_cmd)
    annotation (Line(points={{-230,-90},{-158.7,-90}}, color={0,0,127}, thickness=0.25));
  connect(protezioni.scram, barre.scram)
    annotation (Line(points={{-121.3,-150},{-112,-150},{-112,-118},{-140,-118},{-140,-108.7}}, color={255,0,255}, thickness=0.25));
  connect(scram_manuale, protezioni.manuale)
    annotation (Line(points={{-230,-150},{-158.7,-150}}, color={255,0,255}, thickness=0.25));
  protezioni.n = n;
  protezioni.T_uscita = T_uscita;
  protezioni.portata = portata_rel;
  // Hydraulics
  connect(port_a, canale.infl)
    annotation (Line(points={{150,-200},{150,-60}}, color={0,127,255}, thickness=0.5));
  connect(canale.outfl, port_b)
    annotation (Line(points={{150,60},{150,200}}, color={0,127,255}, thickness=0.5));
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-60,95},{60,-95}}, lineColor={0,0,0}, fillColor={235,240,245}, fillPattern=FillPattern.Solid, radius=60),
      Rectangle(extent={{-38,40},{-30,-60}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-21,40},{-13,-60}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-4,40},{4,-60}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{13,40},{21,-60}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{30,40},{38,-60}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Line(points={{-25.5,85},{-25.5,20}}, color={0,0,0}, thickness=1.5),
      Line(points={{8.5,85},{8.5,20}}, color={0,0,0}, thickness=1.5),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-220,-200},{220,200}}), graphics={Rectangle(extent={{-110,160},{98,30}}, lineColor={232,240,255}, fillColor={232,240,255}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{-106,158},{-56,147}}, textColor={70,70,70}, textString="Neutronics", textStyle={TextStyle.Bold}),
      Rectangle(extent={{30,22},{190,-125}}, lineColor={255,240,230}, fillColor={255,240,230}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{34,20},{114,9}}, textColor={70,70,70}, textString="Fuel and coolant", textStyle={TextStyle.Bold}),
      Rectangle(extent={{-175,-48},{-90,-185}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{-171,-50},{-101,-61}}, textColor={70,70,70}, textString="Rods and scram", textStyle={TextStyle.Bold}),
      Line(points={{6,50},{46,50}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-110,130},{-100,130},{-100,95},{18,95},{18,100},{28,100}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-110,60},{-100,60},{-100,95}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-121,-90},{-100,-90},{-100,60}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{20,50},{20,-100},{37,-100}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{20,70},{205,70},{205,50},{220,50}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{20,50},{20,70}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{140,-172},{-140,-172},{-140,-169}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash)}),
    Documentation(info="<html>
<p>Core of SeaCoreTP (TP-D-05, <code>docs/SEACORETP.md</code>). The TANDEM v1.1 classes are used
<b>unchanged</b>: <code>BaseClasses.Fuel</code> (radial conduction, temperature-dependent UO2 and Zircaloy M5
properties, helium gap), <code>BaseClasses.NeutronicKinetics</code> (point kinetics, Doppler on the Rowlands fuel
temperature, coolant temperature feedback, iodine-xenon) and the channel <code>Flow1DFV_LiquidCoolant</code>, assembled as
in the TANDEM <code>Core</code>. Changes:</p>
<ul>
<li><b>gravity</b>: the channel sits inside <code>ShipFlow1DFV</code> (static head of the ship's effective gravity, TP-D-08);</li>
<li><b>compatibility</b>: SeaCore data records (power, flow, flow area, heights, kinetics, feedback and xenon data), rod
geometry of TANDEM E-SMR with the channel count from the SeaCore flow area (A-TP-COR-03), fission cross section set so
that the TANDEM flux equals <code>dxe.phi_nom</code>, ThermoPower flanges as ports, SeaCore signal interface;</li>
<li><b>SeaCore features added</b>, all through the reactivity input of the TANDEM kinetics (mode <code>Reactivity</code>,
pcm) or through the power given to the fuel: decay heat (<code>DecayHeat</code>, ANS-73), direct heating of the coolant,
samarium, quasi-static xenon, Doppler in sqrt(T), rods with rate-limited positioner and scram (<code>ControlRods</code>) and
worth from the TANDEM calibration form A sin(B z + C) + D with A = &minus;W/2, B = &pi;, C = &pi;/2, D = W/2 (or the SeaCore
S-curve), latching protections (<code>ScramLogic</code>), balancing reactivity computed at initialization.</li>
</ul>
<p>With <code>caloreDecadimento = false</code>, <code>f_moderatore = 0</code>, no samarium, constant rod command and the
ship at rest the model is the TANDEM core (checked against TANDEM in <code>Examples.CoreTANDEM</code>).</p>
</html>"));
end Core;
