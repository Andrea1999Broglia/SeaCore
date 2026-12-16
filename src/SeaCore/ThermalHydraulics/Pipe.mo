within SeaCore.ThermalHydraulics;
model Pipe "Finite-volume pipe with vectorial effective gravity (ship motion) and heat ports"
  import Modelica.Units.SI;
  import Modelica.Constants.pi;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Two-phase medium (the saturation functions are needed)"
    annotation (choicesAllMatching=true);

  outer SeaCore.Environment.ShipMotion nave;

  // Geometry
  parameter Integer nNodi(min=1) = 1 "Number of control volumes";
  parameter SI.Position r_a[3] = {0, 0, 0} "Position of port_a in the ship frame";
  parameter SI.Position r_b[3] = {1, 0, 0} "Position of port_b in the ship frame";
  parameter SI.Length L = sqrt((r_b - r_a)*(r_b - r_a)) "Length of the path (>= distance between the ports)";
  parameter SI.Area A "Flow area (total, if several channels in parallel)";

  // Friction (quadratic, nominal values for the whole pipe)
  parameter SI.PressureDifference dp_nom "Friction pressure drop at the nominal flow";
  parameter SI.MassFlowRate m_flow_nom "Nominal flow";
  parameter SI.MassFlowRate m_flow_small = 1e-3*m_flow_nom "Regularisation flow around zero";
  parameter SeaCore.ThermalHydraulics.Types.FrictionModel attrito=
    SeaCore.ThermalHydraulics.Types.FrictionModel.Nominale
    "Friction model (Nominale: from dp_nom; Darcy: Darcy-Weisbach with Friedel in two phase, dp_nom not used)"
    annotation (Evaluate=true);
  parameter SI.Diameter D_spira = 0 "Coil diameter for helical tubes (0: straight tube); Darcy friction only";
  parameter SeaCore.ThermalHydraulics.Types.TwoPhaseFrictionModel attritoBifase=
    SeaCore.ThermalHydraulics.Types.TwoPhaseFrictionModel.FriedelIto
    "Two-phase correlation of the Darcy model (Colombo: helical coils only)" annotation (Evaluate=true);
  parameter Boolean pressioneRelativa = false
    "true: pressure states relative to p_a_start, resolved on the scale of Pa (stagnant branches); slower in fast transients"
    annotation (Evaluate=true);

  // Heat transfer with the wall
  parameter SeaCore.ThermalHydraulics.Types.HeatTransferModel scambio=
    SeaCore.ThermalHydraulics.Types.HeatTransferModel.Ideale
    "Heat transfer model (Ideale: heatPorts at the fluid temperature)"
    annotation (Evaluate=true, Dialog(group="Heat transfer"));
  parameter SI.Length D_h = sqrt(4*A/pi) "Hydraulic diameter (of one channel)" annotation (Dialog(group="Heat transfer"));
  parameter SI.Area A_scambio = 4*A/D_h*L "Total heat transfer area (wetted perimeter x L)"
    annotation (Dialog(group="Heat transfer"));
  parameter SI.CoefficientOfHeatTransfer alpha_nom = 1e4 "Heat transfer coefficient (Costante model)"
    annotation (Dialog(group="Heat transfer"));
  parameter Real n_Pr(unit="1") = 0.4 "Exponent of Pr in Dittus-Boelter (0.4 fluid heated, 0.3 cooled)"
    annotation (Dialog(group="Heat transfer"));
  parameter Real x_dryout(unit="1") = 0.85 "Dryout quality (Bifase heat transfer only)" annotation (Dialog(group="Heat transfer"));
  parameter Real dx_dryout(unit="1") = 0.02 "Half-width of the blend at dryout (Bifase heat transfer only)"
    annotation (Dialog(group="Heat transfer"));

  // Dynamics and initialization
  parameter Boolean momentoDinamico = false
    "true: fluid inertia on the inner segments (requires nNodi >= 2); the end half-segments are always quasi-static"
    annotation (Evaluate=true);
  parameter SeaCore.ThermalHydraulics.Types.Initialization inizializzazione=
    SeaCore.ThermalHydraulics.Types.Initialization.Regime
    "Initialization mode (at zero flow use RegimePressione)"
    annotation (Evaluate=true);
  parameter Medium.AbsolutePressure p_a_start = 15.5e6 "Initial pressure at side a" annotation (Dialog(tab="Initialization"));
  parameter Medium.AbsolutePressure p_b_start = p_a_start "Initial pressure at side b" annotation (Dialog(tab="Initialization"));
  parameter Medium.Temperature T_start = 573.15 "Initial temperature" annotation (Dialog(tab="Initialization"));
  parameter Medium.SpecificEnthalpy h_start = Medium.specificEnthalpy_pTX(p_a_start, T_start, Medium.X_default)
    "Initial enthalpy" annotation (Dialog(tab="Initialization"));
  parameter Medium.SpecificEnthalpy h_start_nodi[nNodi] = fill(h_start, nNodi)
    "Initial enthalpy per node (profile; uniform h_start by default)" annotation (Dialog(tab="Initialization"));
  parameter SI.MassFlowRate m_flow_start = 0 "Initial flow" annotation (Dialog(tab="Initialization"));

  Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium, m_flow(start=m_flow_start))
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium, m_flow(start=-m_flow_start))
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts[nNodi] "Heat exchange with the wall, per node"
    annotation (Placement(transformation(extent={{-10,40},{10,60}})));

  Medium.BaseProperties medium[nNodi](
    each preferredMediumStates=not pressioneRelativa,
    p(start={p_a_start + (p_b_start - p_a_start)*(i - 0.5)/nNodi for i in 1:nNodi}),
    h(start=h_start_nodi, each stateSelect=StateSelect.prefer)) "Fluid state in the volumes";
  SI.PressureDifference dp_stato[nNodi](
    start={(p_b_start - p_a_start)*(i - 0.5)/nNodi for i in 1:nNodi},
    each nominal=1e4, each stateSelect=if pressioneRelativa then StateSelect.prefer else StateSelect.never)
    "Pressure of the volumes relative to p_a_start (only with pressioneRelativa, otherwise 0)";
  SI.Mass M[nNodi] "Mass in the volumes";
  SI.Energy U[nNodi] "Internal energy in the volumes";
  SI.MassFlowRate m_flow[nNodi + 1](each start=m_flow_start) "Flows on the segments (from a to b)";
  SI.EnthalpyFlowRate H_flow[nNodi + 1] "Enthalpy flows on the segments";
  SI.HeatFlowRate Q_flow[nNodi] "Heat entering the volumes";
  SI.Density d_seg[nNodi + 1] "Density on the segments";
  SI.PressureDifference dp_attrito[nNodi + 1] "Friction loss on the segments";
  SI.PressureDifference dp_gravita[nNodi + 1] "Gravitational contribution d*gEff*dr on the segments";
  SI.PressureDifference dp = port_b.p - port_a.p "Pressure difference between the ports";
  SI.HeatFlowRate Q_tot = sum(Q_flow) "Total heat entering";
  SI.CoefficientOfHeatTransfer alpha[nNodi] "Fluid-wall heat transfer coefficient (0 if Ideale)";
  Real Re[nNodi](each unit="1") "Reynolds number (DittusBoelter only, otherwise 0)";
  Real Pr[nNodi](each unit="1") "Prandtl number (DittusBoelter only, otherwise 0)";

  // Two-phase quantities (computed only with Darcy friction or Bifase heat transfer, otherwise constant)
  Medium.SaturationProperties sat[nNodi] "Saturation at the node pressure";
  Real x[nNodi](each unit="1") "Equilibrium quality (h - h_l)/(h_v - h_l): < 0 subcooled, > 1 superheated";
  SI.Density d_l[nNodi] "Density of saturated liquid";
  SI.Density d_v[nNodi] "Density of saturated vapour";
  SI.DynamicViscosity mu_l[nNodi] "Viscosity of saturated liquid";
  SI.DynamicViscosity mu_v[nNodi] "Viscosity of saturated vapour";
  SI.DynamicViscosity mu[nNodi] "Viscosity of the fluid (in two phase: McAdams homogeneous mean)";
  SI.SurfaceTension sigma[nNodi] "Surface tension";
  SI.ThermalConductivity k_l[nNodi] "Conductivity of saturated liquid (Bifase heat transfer only)";
  SI.ThermalConductivity k_v[nNodi] "Conductivity of saturated vapour (Bifase heat transfer only)";
  SI.SpecificHeatCapacity cp_l[nNodi] "Specific heat of saturated liquid (Bifase heat transfer only)";
  SI.SpecificHeatCapacity cp_v[nNodi] "Specific heat of saturated vapour (Bifase heat transfer only)";
  SI.AbsolutePressure p_sat_parete[nNodi] "Saturation pressure at the wall temperature (Bifase heat transfer only)";
  Real K_attrito[nNodi + 1](each unit="1/(kg.m)")
    "Friction gradient on the segments per unit m_flow*|m_flow| (dp/L = K m|m|), mean of the two adjacent nodes";

  parameter SI.Volume V = A*L "Total volume";
  final parameter Boolean bifase = attrito == SeaCore.ThermalHydraulics.Types.FrictionModel.Darcy
    or scambio == SeaCore.ThermalHydraulics.Types.HeatTransferModel.Bifase
    "true: quality and saturation properties are needed" annotation (Evaluate=true);
  parameter SI.Position r_nodo[nNodi, 3] = {r_a + (i - 0.5)/nNodi*(r_b - r_a) for i in 1:nNodi}
    "Position of the nodes";
protected
  parameter SI.Position r_su[nNodi + 1, 3] = cat(1, {r_a}, r_nodo) "Upstream end of the segments";
  parameter SI.Position r_giu[nNodi + 1, 3] = cat(1, r_nodo, {r_b}) "Downstream end of the segments";
  parameter SI.Length L_seg[nNodi + 1] = cat(1, {L/(2*nNodi)}, fill(L/nNodi, nNodi - 1), {L/(2*nNodi)})
    "Length of the segments";
  parameter SI.Position r_medio[nNodi + 1, 3] = (r_su + r_giu)/2 "Midpoint of the segments";
  parameter SI.Length dr[nNodi + 1, 3] = r_giu - r_su "Vector of the segments (from upstream to downstream)";

initial equation
  if inizializzazione == SeaCore.ThermalHydraulics.Types.Initialization.Regime then
    for i in 1:nNodi loop
      der(medium[i].p) = 0;
      der(medium[i].h) = 0;
    end for;
    if momentoDinamico then
      for j in 2:nNodi loop
        der(m_flow[j]) = 0;
      end for;
    end if;
  elseif inizializzazione == SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione then
    for i in 1:nNodi loop
      der(medium[i].p) = 0;
      medium[i].h = h_start_nodi[i];
    end for;
    if momentoDinamico then
      for j in 2:nNodi loop
        der(m_flow[j]) = 0;
      end for;
    end if;
  else
    for i in 1:nNodi loop
      medium[i].p = p_a_start + (p_b_start - p_a_start)*(i - 0.5)/nNodi;
      medium[i].h = h_start_nodi[i];
    end for;
    if momentoDinamico then
      for j in 2:nNodi loop
        m_flow[j] = m_flow_start;
      end for;
    end if;
  end if;

equation
  assert(not momentoDinamico or nNodi >= 2, "momentoDinamico=true requires nNodi >= 2");

  // Mass and energy balances in the volumes (potential and kinetic energy neglected)
  for i in 1:nNodi loop
    if pressioneRelativa then
      medium[i].p = p_a_start + dp_stato[i];
    else
      dp_stato[i] = 0;
    end if;
    medium[i].Xi = Medium.X_default[1:Medium.nXi];
    M[i] = V/nNodi*medium[i].d;
    U[i] = M[i]*medium[i].u;
    der(M[i]) = m_flow[i] - m_flow[i + 1];
    der(U[i]) = H_flow[i] - H_flow[i + 1] + Q_flow[i];
    heatPorts[i].Q_flow = Q_flow[i];
    if scambio == SeaCore.ThermalHydraulics.Types.HeatTransferModel.Ideale then
      heatPorts[i].T = medium[i].T;
    elseif scambio == SeaCore.ThermalHydraulics.Types.HeatTransferModel.Bifase then
      Q_flow[i] = A_scambio/nNodi*SeaCore.ThermalHydraulics.Correlations.wallHeatFlux(
        heatPorts[i].T, medium[i].T, sat[i].Tsat, medium[i].p, p_sat_parete[i],
        sqrt(((m_flow[i] + m_flow[i + 1])/2)^2 + m_flow_small^2)/A, D_h,
        SeaCore.ThermalHydraulics.Correlations.helicalHeatTransferFactor(D_h, D_spira), x[i], x_dryout, dx_dryout,
        alpha[i], d_l[i], d_v[i], mu_l[i], mu_v[i], k_l[i], k_v[i], cp_l[i], cp_v[i], sigma[i],
        Medium.dewEnthalpy(sat[i]) - Medium.bubbleEnthalpy(sat[i]));
    else
      Q_flow[i] = alpha[i]*A_scambio/nNodi*(heatPorts[i].T - medium[i].T);
    end if;
  end for;

  // Heat transfer coefficient (mean flow of the volume, regularised around zero)
  for i in 1:nNodi loop
    if scambio == SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter then
      Re[i] = sqrt(((m_flow[i] + m_flow[i + 1])/2)^2 + m_flow_small^2)*D_h/(A*Medium.dynamicViscosity(medium[i].state));
      Pr[i] = Medium.specificHeatCapacityCp(medium[i].state)*Medium.dynamicViscosity(medium[i].state)
        /Medium.thermalConductivity(medium[i].state);
      alpha[i] = SeaCore.ThermalHydraulics.Correlations.helicalHeatTransferFactor(D_h, D_spira)
        *((0.023*Re[i]^0.8*Pr[i]^n_Pr)^4 + 3.66^4)^0.25*Medium.thermalConductivity(medium[i].state)/D_h;
    elseif scambio == SeaCore.ThermalHydraulics.Types.HeatTransferModel.Bifase then
      // Single-phase Dittus-Boelter with the fluid properties; in two phase (where it is not used) with those of saturated liquid
      Re[i] = sqrt(((m_flow[i] + m_flow[i + 1])/2)^2 + m_flow_small^2)*D_h/(A*(if noEvent(x[i] <= 0 or x[i] >= 1) then mu[i]
        else mu_l[i]));
      Pr[i] = (if noEvent(x[i] <= 0 or x[i] >= 1) then Medium.specificHeatCapacityCp(medium[i].state)*mu[i]
        /Medium.thermalConductivity(medium[i].state) else cp_l[i]*mu_l[i]/k_l[i]);
      alpha[i] = SeaCore.ThermalHydraulics.Correlations.helicalHeatTransferFactor(D_h, D_spira)
        *((0.023*Re[i]^0.8*Pr[i]^n_Pr)^4 + 3.66^4)^0.25
        *(if noEvent(x[i] <= 0 or x[i] >= 1) then Medium.thermalConductivity(medium[i].state) else k_l[i])/D_h;
    elseif scambio == SeaCore.ThermalHydraulics.Types.HeatTransferModel.Costante then
      Re[i] = 0;
      Pr[i] = 0;
      alpha[i] = alpha_nom;
    else
      Re[i] = 0;
      Pr[i] = 0;
      alpha[i] = 0;
    end if;
  end for;

  // Quality and saturation properties for Darcy friction and Bifase heat transfer (they depend only on the node states)
  for i in 1:nNodi loop
    if bifase then
      sat[i] = Medium.setSat_p(medium[i].p);
      x[i] = (medium[i].h - Medium.bubbleEnthalpy(sat[i]))/(Medium.dewEnthalpy(sat[i]) - Medium.bubbleEnthalpy(sat[i]));
      d_l[i] = Medium.bubbleDensity(sat[i]);
      d_v[i] = Medium.dewDensity(sat[i]);
      mu_l[i] = Medium.dynamicViscosity(Medium.setBubbleState(sat[i]));
      mu_v[i] = Medium.dynamicViscosity(Medium.setDewState(sat[i]));
      sigma[i] = Medium.surfaceTension(sat[i]);
      mu[i] = if noEvent(x[i] <= 0 or x[i] >= 1) then Medium.dynamicViscosity(medium[i].state)
        else 1/(x[i]/mu_v[i] + (1 - x[i])/mu_l[i]);
    else
      sat[i].psat = p_a_start;
      sat[i].Tsat = 373.15;
      x[i] = 0;
      d_l[i] = 0;
      d_v[i] = 0;
      mu_l[i] = 0;
      mu_v[i] = 0;
      mu[i] = 0;
      sigma[i] = 0;
    end if;
    if scambio == SeaCore.ThermalHydraulics.Types.HeatTransferModel.Bifase then
      k_l[i] = Medium.thermalConductivity(Medium.setBubbleState(sat[i]));
      k_v[i] = Medium.thermalConductivity(Medium.setDewState(sat[i]));
      cp_l[i] = Medium.specificHeatCapacityCp(Medium.setBubbleState(sat[i]));
      cp_v[i] = Medium.specificHeatCapacityCp(Medium.setDewState(sat[i]));
      // validity range of IF97 for saturation: 273.16..647.096 K
      p_sat_parete[i] = Medium.saturationPressure(min(max(heatPorts[i].T, 273.16), 647.0));
    else
      k_l[i] = 0;
      k_v[i] = 0;
      cp_l[i] = 0;
      cp_v[i] = 0;
      p_sat_parete[i] = 0;
    end if;
  end for;

  // Enthalpy flows: upwind, blended with regStep for |m| < m_flow_small (no events in stagnant branches)
  H_flow[1] = m_flow[1]*Modelica.Fluid.Utilities.regStep(m_flow[1], inStream(port_a.h_outflow), medium[1].h, m_flow_small);
  for j in 2:nNodi loop
    H_flow[j] = m_flow[j]*Modelica.Fluid.Utilities.regStep(m_flow[j], medium[j - 1].h, medium[j].h, m_flow_small);
  end for;
  H_flow[nNodi + 1] = m_flow[nNodi + 1]*Modelica.Fluid.Utilities.regStep(m_flow[nNodi + 1], medium[nNodi].h,
    inStream(port_b.h_outflow), m_flow_small);

  // Density on the segments
  d_seg[1] = medium[1].d;
  for j in 2:nNodi loop
    d_seg[j] = (medium[j - 1].d + medium[j].d)/2;
  end for;
  d_seg[nNodi + 1] = medium[nNodi].d;

  // Momentum balance on the segments.
  // gEff is affine in r: evaluating it at the midpoint gives the exact integral along the segment.
  for j in 1:nNodi + 1 loop
    dp_gravita[j] = d_seg[j]*(SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, r_medio[j, :])*dr[j, :]);
    if attrito == SeaCore.ThermalHydraulics.Types.FrictionModel.Darcy then
      // gradient with the flow of the segment and the properties of the adjacent nodes: each segment stays a scalar
      // equation (with the mean flow of the nodes the equations of the pipe would form a single nonlinear system)
      K_attrito[j] = if j == 1 then SeaCore.ThermalHydraulics.Correlations.frictionGradient(sqrt(m_flow[1]^2 + m_flow_small^2), A, D_h, D_spira,
          x[1], medium[1].d, mu[1], d_l[1], d_v[1], mu_l[1], mu_v[1], sigma[1], modello=attritoBifase)
        elseif j == nNodi + 1 then SeaCore.ThermalHydraulics.Correlations.frictionGradient(sqrt(m_flow[nNodi + 1]^2 + m_flow_small^2), A, D_h, D_spira,
          x[nNodi], medium[nNodi].d, mu[nNodi], d_l[nNodi], d_v[nNodi], mu_l[nNodi], mu_v[nNodi], sigma[nNodi], modello=attritoBifase)
        else (SeaCore.ThermalHydraulics.Correlations.frictionGradient(sqrt(m_flow[j]^2 + m_flow_small^2), A, D_h, D_spira,
          x[j - 1], medium[j - 1].d, mu[j - 1], d_l[j - 1], d_v[j - 1], mu_l[j - 1], mu_v[j - 1], sigma[j - 1], modello=attritoBifase)
          + SeaCore.ThermalHydraulics.Correlations.frictionGradient(sqrt(m_flow[j]^2 + m_flow_small^2), A, D_h, D_spira,
          x[j], medium[j].d, mu[j], d_l[j], d_v[j], mu_l[j], mu_v[j], sigma[j], modello=attritoBifase))/2;
      dp_attrito[j] = K_attrito[j]*L_seg[j]*Modelica.Fluid.Utilities.regSquare(m_flow[j], m_flow_small);
    else
      K_attrito[j] = 0;
      dp_attrito[j] = dp_nom*L_seg[j]/L*Modelica.Fluid.Utilities.regSquare(m_flow[j], m_flow_small)/m_flow_nom^2;
    end if;
  end for;
  0 = port_a.p - medium[1].p + dp_gravita[1] - dp_attrito[1];
  for j in 2:nNodi loop
    if momentoDinamico then
      L_seg[j]/A*der(m_flow[j]) = medium[j - 1].p - medium[j].p + dp_gravita[j] - dp_attrito[j];
    else
      0 = medium[j - 1].p - medium[j].p + dp_gravita[j] - dp_attrito[j];
    end if;
  end for;
  0 = medium[nNodi].p - port_b.p + dp_gravita[nNodi + 1] - dp_attrito[nNodi + 1];

  // Fluid ports
  port_a.m_flow = m_flow[1];
  port_b.m_flow = -m_flow[nNodi + 1];
  port_a.h_outflow = medium[1].h;
  port_b.h_outflow = medium[nNodi].h;
  port_a.Xi_outflow = medium[1].Xi;
  port_b.Xi_outflow = medium[nNodi].Xi;
  port_a.C_outflow = inStream(port_b.C_outflow);
  port_b.C_outflow = inStream(port_a.C_outflow);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,40},{100,-40}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.HorizontalCylinder),
      Line(points={{-55,0},{55,0}}, color={255,255,255}, thickness=1, arrow={Arrow.None,Arrow.Filled}),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-72}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,40},{100,-40}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.HorizontalCylinder),
      Line(points={{-55,0},{55,0}}, color={255,255,255}, thickness=1, arrow={Arrow.None,Arrow.Filled}),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Finite volumes, staggered grid (N volumes, N + 1 flow segments)", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="dM_i/dt = m_i - m_(i+1)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="dU_i/dt = H_i - H_(i+1) + Q_i     (upwind enthalpy)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="p_(i-1) - p_i = Δp_friction - ρ g_eff(r)·Δr", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="Q_i = α A/N (T_wall,i - T_i)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-30},{470,-46}}, textColor={0,0,0}, textString="friction: nominal or Darcy;  α: constant, Dittus-Boelter", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-52},{470,-68}}, textColor={0,0,0}, textString="or two-phase (boiling, dryout, post-dryout)", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>a-v-b structure: <code>nNodi</code> volumes with dynamic mass and energy balances,
<code>nNodi+1</code> flow segments (half-segments at the ends). On each segment:</p>
<pre>  L_j/A * dm_j/dt = p_up - p_down + d_j * gEff(r_mid)·(r_down - r_up) - dp_friction_j</pre>
<p>The effective gravity comes from <code>outer Environment.ShipMotion nave</code>. The Coriolis force on the
moving fluid is perpendicular to the pipe axis and does not enter the one-dimensional balance.</p>
<p>Heat transfer (<code>scambio</code>): <code>Ideale</code> puts the heat ports at the fluid temperature;
<code>Costante</code> and <code>DittusBoelter</code> use Q_i = alpha_i*A_scambio/nNodi*(T_port - T_fluid),
with Nu = ((0.023 Re^0.8 Pr^n)^4 + 3.66^4)^(1/4) (blend with laminar flow) and IF97 transport properties in the node.
Dittus-Boelter holds only in single phase.</p>
<p><code>Bifase</code> heat transfer (once-through SG): Dittus-Boelter in single phase, Chen in boiling (extended to
subcooled boiling), Groeneveld after dryout (quality <code>x_dryout</code>), blended without events; in the coil the
single-phase convection is increased by 1 + 3.5 D/D<sub>coil</sub> (see <code>Correlazioni.flussoTermicoBifase</code>).</p>
<p>Friction (<code>attrito</code>): <code>Nominale</code> scales dp_nom with (m/m_nom)<sup>2</sup>, without dependence
on density (suitable for single-phase circuits). <code>Darcy</code> uses dp/L = f k<sub>coil</sub> &phi;<sup>2</sup>
G|G|/(2 D<sub>h</sub> &rho;<sub>ref</sub>): in single phase f(Re) and &rho; of the node; in two phase the all-liquid f,
&rho;<sub>l</sub> and the Friedel multiplier (MSL, <code>TwoPhaseMultiplierFriedel</code>); Ito's k<sub>coil</sub> if
<code>D_spira</code> &gt; 0. The gradient of a segment is the mean of the gradients computed with the properties of
the two adjacent nodes and with the flow of the segment itself.</p>
<p>Limits: single-component medium; kinetic and potential energy neglected in the energy balance;
the end half-segments are always quasi-static (so the pipe connects to flow sources
or to other pipes without constraints on the states).</p>
<p>Warning: with <code>momentoDinamico=true</code> and water (nearly incompressible) high-frequency acoustic
modes appear, poorly damped at low flow: the simulation becomes very slow.
Use it only when the inertia of the fluid column matters (e.g. flow oscillations in a circuit).</p>
<p>Warning: near zero flow (closed or stagnant branches) the flow depends on pressure differences
of a few Pa, below the resolution of the solver on the absolute pressure (relative tolerance x 15 MPa = 15 Pa):
with a too small <code>m_flow_small</code> the integration stalls. In stagnant branches use
<code>pressioneRelativa=true</code>: the states become the pressures relative to <code>p_a_start</code>, resolved
on the scale of mPa. Then <code>m_flow_small</code> = 1e-3*m_flow_nom is enough (without: 0.1*m_flow_nom) and the
head is exact within 1 Pa (verified on a closed column in roll, <code>TestColumnStagnant</code>).
Do not use it in branches with full flow: the finer resolution makes fast transients much slower.</p>
</html>"));
end Pipe;
