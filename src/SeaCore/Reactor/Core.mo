within SeaCore.Reactor;
model Core "PWR core: neutronics, fuel, coolant (FluidPort), rods and protections"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Coolant medium"
    annotation (choicesAllMatching=true);

  // Data
  parameter SeaCore.Reactor.Data.Core dn = SeaCore.Reactor.Data.Core()
    "Thermal and hydraulic data" annotation (choicesAllMatching=true);
  parameter SeaCore.Reactor.Data.Kinetics dcin = SeaCore.Reactor.Data.U235_6groups()
    "Kinetics" annotation (choicesAllMatching=true);
  parameter SeaCore.Reactor.Data.Decay ddec = SeaCore.Reactor.Data.ANS73_11groups()
    "Decay heat" annotation (choicesAllMatching=true);
  parameter SeaCore.Reactor.Data.Xenon dxe = SeaCore.Reactor.Data.Xenon() "Xenon";
  parameter SeaCore.Reactor.Data.Feedbacks dfb = SeaCore.Reactor.Data.Feedbacks() "Feedback";
  parameter SeaCore.Reactor.Data.Rods dbarre = SeaCore.Reactor.Data.Rods() "Rods";

  // Discretisation and initial state
  parameter Integer nNodi(min=1) = 1 "Axial nodes (fuel and coolant)";
  parameter Real forma[nNodi](each unit="1") = SeaCore.Reactor.Components.cosineShape(nNodi, dn.H_attiva,
    dn.H_attiva + 2*dn.delta_estrapolazione) "Axial power shape (sum = 1), truncated cosine by default";
  parameter Real n_start(unit="1") = 1 "Initial relative power (steady state)";
  parameter Real z_barre_start(unit="1") = 0.5 "Initial rod withdrawal";
  parameter Boolean xenoEquilibrio = true "true: xenon in equilibrium with n_start";
  parameter Boolean xenoQuasiStatico = false "true: xenon always in equilibrium with the current power (maps)"
    annotation (Evaluate=true);
  parameter Boolean samario = false "true: Pm-149 / Sm-149 chain in the reactivity (in equilibrium with n_start at the start)"
    annotation (Evaluate=true);
  parameter SeaCore.Reactor.Data.Samarium dsm = SeaCore.Reactor.Data.Samarium() "Samarium";
  parameter Real m_flow_small_rel(unit="1") = 1e-2 "Regularisation flow relative to the nominal one";

  // Protections
  parameter Real n_max(unit="1") = 1.18 "Overpower threshold" annotation (Dialog(group="Protections"));
  parameter SI.Temperature T_uscita_max = 603.15 "High outlet temperature threshold" annotation (Dialog(group="Protections"));
  parameter Real portata_min(unit="1") = 0.85 "Low relative flow threshold" annotation (Dialog(group="Protections"));

  // Excess reactivity compensated at the start: the core starts critical
  parameter Real rho_bias(unit="1", fixed=false)
    "Balancing reactivity (computed at initialization: zero total reactivity at t = 0)";

  // Interfaces
  Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium) "Coolant inlet (bottom)"
    annotation (Placement(transformation(extent={{130,-210},{150,-190}}), iconTransformation(extent={{-10,-110},{10,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium) "Coolant outlet (top)"
    annotation (Placement(transformation(extent={{130,190},{150,210}}), iconTransformation(extent={{-10,90},{10,110}})));
  Modelica.Blocks.Interfaces.RealInput z_cmd(unit="1") "Commanded rod withdrawal (0..1)"
    annotation (Placement(transformation(extent={{-240,-100},{-220,-80}}), iconTransformation(extent={{-120,50},{-100,70}})));
  Modelica.Blocks.Interfaces.BooleanInput scram_manuale "Manual scram"
    annotation (Placement(transformation(extent={{-240,-160},{-220,-140}}), iconTransformation(extent={{-120,-30},{-100,-10}})));
  Modelica.Blocks.Interfaces.RealOutput P_termica(unit="W") "Total thermal power"
    annotation (Placement(transformation(extent={{220,30},{240,50}}), iconTransformation(extent={{100,-10},{120,10}})));

  // Components
  SeaCore.Reactor.Components.PointKinetics cinetica(dati=dcin, n_start=n_start)
    annotation (Placement(transformation(extent={{-83,22},{-47,58}})));
  SeaCore.Reactor.Components.DecayHeat decadimento(dati=ddec, n_start=n_start)
    annotation (Placement(transformation(extent={{-16,24},{16,56}})));
  SeaCore.Reactor.Components.XenonIodine xeno(dati=dxe, n_start=n_start, inizioEquilibrio=xenoEquilibrio,
    quasiStatico=xenoQuasiStatico)
    annotation (Placement(transformation(extent={{-50,85},{-80,115}})));
  SeaCore.Reactor.Components.SamariumPromethium samarioPromezio(dati=dsm, dxe=dxe, n_start=n_start) if samario
    annotation (Placement(transformation(extent={{-50,135},{-80,165}})));
  SeaCore.Reactor.Components.Fuel combustibile(nNodi=nNodi, C=dn.C_comb, UA=dn.UA_comb, forma=forma)
    annotation (Placement(transformation(extent={{38,-22},{82,22}})));
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow riscaldamentoDiretto[nNodi]
    "Power deposited directly in the coolant"
    annotation (Placement(transformation(extent={{47,57},{73,83}})));
  SeaCore.Reactor.Components.Feedbacks retroazioni(dati=dfb)
    annotation (Placement(transformation(extent={{-49,-41},{-81,-9}})));
  SeaCore.Reactor.Components.ControlRods barre(dati=dbarre, z_start=z_barre_start)
    annotation (Placement(transformation(extent={{-157,-107},{-123,-73}})));
  SeaCore.Reactor.Components.ScramLogic protezioni(n_max=n_max, T_uscita_max=T_uscita_max,
    portata_min=portata_min)
    annotation (Placement(transformation(extent={{-157,-167},{-123,-133}})));
  SeaCore.ThermalHydraulics.Pipe refrigerante(redeclare package Medium = Medium,
    nNodi=nNodi, r_a=dn.r_ingresso, r_b=dn.r_uscita, A=dn.A_passaggio,
    dp_nom=dn.dp_nom, m_flow_nom=dn.m_flow_nom, m_flow_small=m_flow_small_rel*dn.m_flow_nom,
    p_a_start=dn.p_nom, T_start=dn.T_uscita_nom, m_flow_start=dn.m_flow_nom) "Coolant channel"
    annotation (Placement(transformation(extent={{-60,-20},{60,20}}, rotation=90, origin={140,0})));

  // Output and diagnostic quantities
  Real n(unit="1") = cinetica.n "Relative fission power";
  Real rho_totale(unit="1") = cinetica.rho "Total reactivity";
  SI.Temperature T_ingresso = Medium.temperature(Medium.setState_phX(
    port_a.p, inStream(port_a.h_outflow), Medium.X_default)) "Inlet temperature";
  SI.Temperature T_uscita = refrigerante.medium[nNodi].T "Outlet temperature";
  SI.Temperature T_moderatore "Mean moderator temperature (trapezoids over inlet and nodes)";
  SI.Temperature T_combustibile = combustibile.T_media "Mean fuel temperature";
  Real portata_rel(unit="1") = refrigerante.m_flow[1]/dn.m_flow_nom "Relative flow";

protected
  Modelica.Blocks.Interfaces.RealInput rho_Sm(unit="1") "Samarium reactivity (0 if samario = false)"
  annotation (Placement(transformation(extent={{-5,-5},{5,5}}, rotation=180, origin={-115,150})));

initial equation
  barre.rho + retroazioni.rho + xeno.rho_Xe + rho_Sm + rho_bias = 0;

equation
  // Reactivity and power
  cinetica.rho = barre.rho + retroazioni.rho + xeno.rho_Xe + rho_Sm + rho_bias;
  connect(cinetica.n, samarioPromezio.n)
    annotation (Line(points={{-45.2,40},{-30,40},{-30,150},{-48.5,150}}, color={0,0,127}, thickness=0.25));
  connect(samarioPromezio.rho_Sm, rho_Sm)
    annotation (Line(points={{-81.5,150},{-115,150}}, color={0,0,127}, thickness=0.25));
  if not samario then
    rho_Sm = 0;
  end if;
  connect(cinetica.n, decadimento.n)
    annotation (Line(points={{-45.2,40},{-17.6,40}}, color={0,0,127}, thickness=0.25));
  connect(cinetica.n, xeno.n)
    annotation (Line(points={{-45.2,40},{-30,40},{-30,100},{-48.5,100}}, color={0,0,127}, thickness=0.25));
  P_termica = dn.P_nom*decadimento.q;
  combustibile.P = (1 - dn.f_moderatore)*P_termica;
  for i in 1:nNodi loop
    riscaldamentoDiretto[i].Q_flow = dn.f_moderatore*forma[i]*P_termica;
  end for;

  // Thermal model and feedback
  connect(combustibile.heatPorts, refrigerante.heatPorts)
    annotation (Line(points={{82,0},{130,0}}, color={191,0,0}, thickness=0.5));
  connect(riscaldamentoDiretto.port, refrigerante.heatPorts)
    annotation (Line(points={{73,70},{105,70},{105,0},{130,0}}, color={191,0,0}, thickness=0.5));
  T_moderatore = (T_ingresso/2 + sum(refrigerante.medium[i].T for i in 1:nNodi - 1)
    + refrigerante.medium[nNodi].T/2)/nNodi;
  retroazioni.Tf = combustibile.T_media;
  retroazioni.Tm = T_moderatore;

  // Rods and protections
  connect(z_cmd, barre.z_cmd)
    annotation (Line(points={{-230,-90},{-158.7,-90}}, color={0,0,127}, thickness=0.25));
  connect(protezioni.scram, barre.scram)
    annotation (Line(points={{-121.3,-150},{-112,-150},{-112,-118},{-140,-118},{-140,-108.7}}, color={255,0,255}, thickness=0.25));
  connect(scram_manuale, protezioni.manuale)
    annotation (Line(points={{-230,-150},{-158.7,-150}}, color={255,0,255}, thickness=0.25));
  protezioni.n = cinetica.n;
  protezioni.T_uscita = T_uscita;
  protezioni.portata = portata_rel;

  // Hydraulics
  connect(port_a, refrigerante.port_a)
    annotation (Line(points={{140,-200},{140,-60}}, color={0,127,255}, thickness=0.5));
  connect(refrigerante.port_b, port_b)
    annotation (Line(points={{140,60},{140,200}}, color={0,127,255}, thickness=0.5));

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-60,95},{60,-95}}, lineColor={0,0,0}, fillColor={235,240,245}, fillPattern=FillPattern.Solid, radius=60),
      Rectangle(extent={{-38,40},{-30,-60}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-21,40},{-13,-60}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-4,40},{4,-60}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{13,40},{21,-60}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{30,40},{38,-60}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Line(points={{-25.5,85},{-25.5,20}}, color={0,0,0}, thickness=1.5),
      Line(points={{8.5,85},{8.5,20}}, color={0,0,0}, thickness=1.5),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-220,-200},{220,200}}), graphics={Rectangle(extent={{-110,185},{22,-55}}, lineColor={232,240,255}, fillColor={232,240,255}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{-106,183},{-56,172}}, textColor={70,70,70}, textString="Neutronics", textStyle={TextStyle.Bold}),
      Rectangle(extent={{30,100},{175,-100}}, lineColor={255,240,230}, fillColor={255,240,230}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{34,98},{114,87}}, textColor={70,70,70}, textString="Fuel and coolant", textStyle={TextStyle.Bold}),
      Rectangle(extent={{-175,-48},{-90,-185}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{-171,-50},{-101,-61}}, textColor={70,70,70}, textString="Rods and scram", textStyle={TextStyle.Bold}),
      Line(points={{-81,100},{-100,100},{-100,40},{-85,40}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-110,150},{-100,150},{-100,100}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-83,-25},{-100,-25},{-100,40}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-121,-90},{-100,-90},{-100,-25}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{18,40},{28,40},{28,0},{36,0}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{28,40},{28,70},{47,70}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{28,40},{200,40},{220,40}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{84,-13},{94,-13},{94,-30},{-47,-30}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{130,-172},{-140,-172},{-140,-169}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash)}),
    Documentation(info="<html>
<p>Total reactivity = rods + feedback (Doppler, moderator) + xenon + samarium (optional, <code>samario</code>)
+ <code>rho_bias</code>.
<code>rho_bias</code> is computed at initialization so that the core starts critical at
<code>n_start</code>, with the rods at <code>z_barre_start</code>, xenon at equilibrium and temperatures at steady state.</p>
<p>The thermal power (prompt fission + decay) goes for the fraction <code>dn.f_moderatore</code> (2.6%)
directly into the coolant, with the same axial shape, and for the rest into the fuel.</p>
<p>The coolant is a <code>ThermalHydraulics.Pipe</code>: the hydrostatic gradient feels the motion
of the ship (requires <code>inner Environment.ShipMotion nave</code>). The moderator temperature for the
feedback is the trapezoidal mean of inlet and nodes: with nNodi = 1 it is (T_inlet + T_outlet)/2.</p>
<p>With <code>nNodi &gt; 1</code> the power follows a truncated cosine by default (<code>Componenti.formaCoseno</code>,
active height and extrapolation distance from <code>dn</code>).</p>
<p>Requires the input <code>z_cmd</code> to equal <code>z_barre_start</code> at the start.</p>
</html>"));
end Core;
