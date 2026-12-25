within SeaCore.SteamGenerator;
model HelicalSteamGeneratorQS
  "Once-through helical-tube SG with quasi-static secondary: algebraic enthalpy profile along the tube, dynamic wall, transport delay at the outlet"
  extends SeaCore.SteamGenerator.Interfaces.OnceThroughModule;
  import Modelica.Units.SI;
  import Modelica.Constants.pi;

  outer SeaCore.Environment.ShipMotion nave
    annotation (Placement(transformation(extent={{-89,67},{-67,89}})));

  parameter Integer m(min=1) = 4 "Secondary sub-nodes per wall node (the secondary has no states)";
  parameter Boolean usaRitardo = true "true: outlet enthalpy with a first-order lag tau = M/m (renewal of the tubes)"
    annotation (Evaluate=true);
  parameter SI.MassFlowRate m_flow_small = 0.01*d.m_vapore "Regularisation of the flow around zero";
  parameter Real dx_dryout(unit="1") = 0.02 "Half-width of the blend at dryout (as in Tubo)";
  parameter Real n_Pr(unit="1") = 0.4 "Exponent of Pr in Dittus-Boelter (fluid heated)";
  parameter SI.Time tau_min = 1 "Minimum lag";
  parameter SI.PressureDifference dp_gravita_nom = 0
    "Net gravitational contribution of the column in the tubes (included in dp_profilo_nom, which is the total loss of G-07)";
  parameter SI.PressureDifference dp_profilo_nom = 3.67e5
    "Secondary loss at the nominal flow (G-07) for the pressure of the sub-nodes: the profile uses an estimated
    pressure, not the one computed by the profile itself, so the march stays a chain without algebraic loops";

  final parameter Integer N = n*m "Secondary sub-nodes";
  final parameter SI.Length L = d.L_tubo;
  final parameter SI.Length dL = L/N "Length of a sub-node";
  final parameter SI.Area A = d.A_tubi;
  final parameter SI.Length P = d.N_tubi*pi*d.D_i "Total wetted perimeter";
  final parameter Real e[3] = (r_uscita - r_ingresso)/L "Displacement in the ship frame per metre of tube";
  final parameter Real k_elica(unit="1") = SeaCore.ThermalHydraulics.Correlations.helicalHeatTransferFactor(d.D_i, d.D_spira);

  SeaCore.ThermalHydraulics.PlaneWall parete(nNodi=n, A=d.A_parete, s=d.s_tubo, lambda=d.lambda_tubo,
    rho=d.rho_tubo, c=d.c_tubo, regimeIniziale=false, T_start=T_parete_start,
    T_start_nodi=T_parete_start_nodi)
    "Tube wall from the start temperatures (steady-state profile in the ship): with der(T) = 0 at the start the wall
    temperatures become initial unknowns coupled to the primary at steady state and to the whole profile, and omc does not
    finish the tearing of the initial system"
    annotation (Placement(transformation(extent={{-45,-25},{45,25}}, rotation=90, origin={-40,0})));
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow verso_fluido[n] "Heat from the inner face of the wall to the fluid"
    annotation (Placement(transformation(extent={{22,-12},{-2,12}})));

  // Flow and pressures (no mass storage in the secondary)
  SI.MassFlowRate m_flow = port_alimento.m_flow "Flow in the tubes (equal at inlet and outlet)";
  SI.MassFlowRate m_reg = sqrt(m_flow^2 + m_flow_small^2) "Regularised flow";
  Medium.AbsolutePressure p_in = port_alimento.p "Inlet pressure (from the estimated losses)";
  Medium.AbsolutePressure p_out = port_vapore.p;
  SI.PressureDifference dp_stima = dp_profilo_nom*Modelica.Fluid.Utilities.regSquare(m_flow, m_flow_small)/d.m_vapore^2
    "Estimated loss at the current flow (only for the properties along the profile)";
  Medium.SaturationProperties sat_in = Medium.setSat_p(p_out + dp_stima);
  Medium.SaturationProperties sat_out = Medium.setSat_p(p_out);
  Medium.SaturationProperties sat_m = Medium.setSat_p(p_out + dp_stima/2) "Mean saturation (transport properties)";
  SI.Density d_l = Medium.bubbleDensity(sat_m);
  SI.Density d_v = Medium.dewDensity(sat_m);
  SI.DynamicViscosity mu_l = Medium.dynamicViscosity(Medium.setBubbleState(sat_m));
  SI.DynamicViscosity mu_v = Medium.dynamicViscosity(Medium.setDewState(sat_m));
  SI.ThermalConductivity k_l = Medium.thermalConductivity(Medium.setBubbleState(sat_m));
  SI.ThermalConductivity k_v = Medium.thermalConductivity(Medium.setDewState(sat_m));
  SI.SpecificHeatCapacity cp_l = Medium.specificHeatCapacityCp(Medium.setBubbleState(sat_m));
  SI.SpecificHeatCapacity cp_v = Medium.specificHeatCapacityCp(Medium.setDewState(sat_m));
  SI.SurfaceTension sigma = Medium.surfaceTension(sat_m);

  // Profile along the tube (explicit march from the bottom: state of the sub-node at its inlet)
  Medium.SpecificEnthalpy h[N + 1] "Enthalpy at the inlet of the sub-nodes (h[N + 1]: steady-state outlet)";
  Medium.AbsolutePressure p_j[N] = {p_out + dp_stima*(1 - (j - 0.5)/N) for j in 1:N}
    "Pressure of the sub-nodes (estimated, linear from inlet to outlet)";
  Medium.ThermodynamicState st[N] = {Medium.setState_phX(p_j[j], h[j]) for j in 1:N};
  SI.Temperature T_f[N] = {Medium.temperature(st[j]) for j in 1:N} "Fluid temperature";
  SI.Density rho_f[N] = {Medium.density(st[j]) for j in 1:N};
  SI.DynamicViscosity mu_f[N] = {Medium.dynamicViscosity(st[j]) for j in 1:N};
  Medium.SpecificEnthalpy h_l[N] = {Medium.bubbleEnthalpy(sat_in) + (Medium.bubbleEnthalpy(sat_out)
    - Medium.bubbleEnthalpy(sat_in))*(j - 0.5)/N for j in 1:N};
  Medium.SpecificEnthalpy h_v[N] = {Medium.dewEnthalpy(sat_in) + (Medium.dewEnthalpy(sat_out)
    - Medium.dewEnthalpy(sat_in))*(j - 0.5)/N for j in 1:N};
  SI.Temperature T_sat[N] = {sat_in.Tsat + (sat_out.Tsat - sat_in.Tsat)*(j - 0.5)/N for j in 1:N};
  Real x[N](each unit="1") = {(h[j] - h_l[j])/(h_v[j] - h_l[j]) for j in 1:N} "Equilibrium quality";
  SI.CoefficientOfHeatTransfer alpha_1f[N] "Single-phase Dittus-Boelter (saturated liquid in two phase)";
  SI.AbsolutePressure p_sat_parete[n] "Saturation pressure at the wall temperature";
  Real q_grezzo[N](each unit="W/m2") "Flux of the correlations with the mean wall temperature";
  Real q[N](each unit="W/m2") "Wall-fluid heat flux (with the half-thickness resistance in series)";
  final parameter Real R_mezza(unit="m2.K/W") = d.s_tubo/(2*d.lambda_tubo) "Resistance of half the wall thickness";
  parameter SI.TemperatureDifference dT_reg = 0.1
    "Regularisation of the effective wall-fluid coefficient around dT = 0 (relative error (dT_reg/dT)^2 on the flux)";
  Real alpha_eff[N](each unit="W/(m2.K)") "Effective coefficient q_grezzo/dT (>= 0) for the half wall in series";
  Real dTdh[N](each unit="K.kg/J")
    "Temperature change per unit enthalpy: 1/cp in single phase, 0 in two phase, blended continuously (+-0.01 of
    quality around 0 and 1: with a jump the heat of the sub-node changed abruptly when a boundary crossed the node)";
  Real ntu[N](each unit="1") "Number of transfer units of the sub-node";
  SI.HeatFlowRate Q_sub[N] "Heat of the sub-node (effectiveness 1 - exp(-NTU): the fluid does not exceed the wall temperature)";
  SI.HeatFlowRate Q_eff[N] = {m_flow*(h[j + 1] - h[j]) for j in 1:N}
    "Heat actually carried away by the fluid, taken from the wall: with the true flow, not with m_reg. With m_reg (until
    2026-12-15) the wall gave heat to a fictitious flow of 1 % of the nominal one also at zero flow: up to 0.9 MW per
    isolated module, lost from the primary (L-13). The regularised flow stays only in the march along the tube";
  SI.SpecificEnthalpy dh_lim[N] "Distance of the inlet enthalpy of the sub-node from the enthalpy at the wall temperature";
  Medium.SpecificEnthalpy h_parete[N]
    "Approximate enthalpy of the fluid at the wall temperature (limit of the march at low flow)";
  SI.PressureDifference dp_attrito[N];
  SI.PressureDifference dp_gravita[N];
  SI.Mass M_tubi = sum(rho_f)*A*dL "Mass in the tubes (quasi-static profile)";

  // Outlet with transport delay
  Medium.SpecificEnthalpy h_uscita(start=h_start_tubi[n]) "Enthalpy at the outlet (delayed)";
  SI.Time tau = max(M_tubi/m_reg, tau_min) "Renewal time of the tubes";

initial equation
  if usaRitardo then
    h_uscita = h[N + 1];
  end if;

equation
  connect(heatPorts_primario, parete.heatPorts_a)
    annotation (Line(points={{-100,0},{-52.5,0}}, color={191,0,0}, thickness=0.5));
  connect(verso_fluido.port, parete.heatPorts_b)
    annotation (Line(points={{-2,0},{-27.5,-0}}, color={191,0,0}, thickness=0.5));

  // Mass: no storage in the secondary
  port_vapore.m_flow = -port_alimento.m_flow;
  h[1] = inStream(port_alimento.h_outflow);
  for i in 1:n loop
    p_sat_parete[i] = Medium.saturationPressure(min(max(parete.T[i], 273.16), 647.0));
  end for;
  for j in 1:N loop
    alpha_1f[j] = k_elica*((0.023*(m_reg*d.D_i/(A*(if noEvent(x[j] <= 0 or x[j] >= 1) then mu_f[j] else mu_l)))^0.8
      *(if noEvent(x[j] <= 0 or x[j] >= 1) then Medium.specificHeatCapacityCp(st[j])*mu_f[j]/Medium.thermalConductivity(st[j])
      else cp_l*mu_l/k_l)^n_Pr)^4 + 3.66^4)^0.25
      *(if noEvent(x[j] <= 0 or x[j] >= 1) then Medium.thermalConductivity(st[j]) else k_l)/d.D_i;
    // explicit flux: correlations with the mean wall temperature (state) and half the thickness in series,
    // q = dT/(R_mezza + dT/q_grezzo); with the surface temperature each flux depends on itself and omc merges all
    // the nodes into a single nonlinear system
    // Written as q = q_grezzo/(1 + R_mezza alpha_eff), with alpha_eff = q_grezzo/dT >= 0 regularised at dT = 0: the form
    // dT q_grezzo/(dT + R_mezza q_grezzo) is singular when q_grezzo and dT have opposite signs (stagnant steam after
    // the isolation, 1 < x < 1.1: the post-dryout blend of flussoTermicoBifase refers to T_sat, not to the steam; Scram
    // of 2026-10-01 stuck at 1513 s); with equal signs it coincides with the previous form within (dT_reg/dT)^2
    alpha_eff[j] = max(q_grezzo[j]*(parete.T[div(j - 1, m) + 1] - T_f[j]), 0)
      /((parete.T[div(j - 1, m) + 1] - T_f[j])^2 + dT_reg^2);
    q[j] = alpha_eff[j]/(1 + R_mezza*alpha_eff[j])*(parete.T[div(j - 1, m) + 1] - T_f[j])
      "Zero if the correlation has the opposite sign of dT (with q = q_grezzo the steam was heated above the wall)";
    q_grezzo[j] = SeaCore.ThermalHydraulics.Correlations.wallHeatFlux(parete.T[div(j - 1, m) + 1],
      T_f[j], T_sat[j], p_j[j], p_sat_parete[div(j - 1, m) + 1], m_reg/A, d.D_i, k_elica, x[j], d.x_dryout, dx_dryout,
      alpha_1f[j], d_l, d_v, mu_l, mu_v, k_l, k_v, cp_l, cp_v, sigma, h_v[j] - h_l[j]);
    // Heat of the sub-node with the exact solution for an isothermal wall: Q = q P dL (1 - exp(-NTU))/NTU. With the flux
    // evaluated at the inlet of the sub-node the explicit march is unstable at low flow (crash stop, 2026-10-01: the
    // fluid exceeded the wall temperature and the enthalpy left the range of IF97); at nominal NTU is small and Q = q P dL
    dTdh[j] = (Modelica.Fluid.Utilities.regStep(x[j], 0, 1, 0.01) + Modelica.Fluid.Utilities.regStep(x[j] - 1, 1, 0, 0.01))
      /Medium.specificHeatCapacityCp(Medium.setState_phX(p_j[j], if noEvent(x[j] < 0.5) then min(h[j], h_l[j] - 1e3)
      else max(h[j], h_v[j] + 1e3), Medium.X_default));
    ntu[j] = alpha_eff[j]/(1 + R_mezza*alpha_eff[j])*P*dL*dTdh[j]/m_reg "q/dT without dividing by dT";
    Q_sub[j] = q[j]*P*dL*(if noEvent(ntu[j] > 1e-6) then (1 - exp(-ntu[j]))/ntu[j] else 1);
    h_parete[j] = Modelica.Fluid.Utilities.regStep(parete.T[div(j - 1, m) + 1] - T_sat[j],
      h_v[j] + cp_v*(parete.T[div(j - 1, m) + 1] - T_sat[j]), h_l[j] - cp_l*(T_sat[j] - parete.T[div(j - 1, m) + 1]), 0.5)
      "Continuous around T_sat (+-0.5 K): with the wall at saturation the fluid can have any quality";
    // Soft limit at the enthalpy of the fluid at the wall temperature: in two phase dT/dh = 0, the NTU gives no limit and at
    // minimum flow (tripped TG, isolation) a just saturated sub-node reached 4.1 MJ/kg, steam at 800 K with the wall at
    // 570 K (IF97 out of range: ScattoTurbinaIPWR at 1540 s, ScramIPWR at 1514 s, 2026-10-02). Smooth minimum of norm 4
    // between the increment and the distance from the limit (at nominal the error is about (dh/dh_lim)^4/4, 1e-6): with a
    // hard min/max the sub-nodes switched from one branch to the other and the step size collapsed after a step change
    dh_lim[j] = h_parete[j] - h[j];
    h[j + 1] = h[j] + (if noEvent(Q_sub[j]*dh_lim[j] > 0) then Q_sub[j]/m_reg*abs(dh_lim[j])
      /((Q_sub[j]/m_reg)^4 + dh_lim[j]^4 + 1)^0.25 else 0)
      "Energy: the heat of the sub-node goes to the flow (no storage), at most up to the wall temperature";
    dp_attrito[j] = SeaCore.ThermalHydraulics.Correlations.frictionGradient(m_reg, A, d.D_i, d.D_spira, x[j], rho_f[j],
      if noEvent(x[j] <= 0 or x[j] >= 1) then mu_f[j] else 1/(x[j]/mu_v + (1 - x[j])/mu_l), d_l, d_v, mu_l, mu_v, sigma)
      *dL*Modelica.Fluid.Utilities.regSquare(m_flow, m_flow_small);
    dp_gravita[j] = rho_f[j]*(SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, r_ingresso + (j - 0.5)*dL*e)*e)*dL;
  end for;
  for i in 1:n loop
    verso_fluido[i].Q_flow = -sum(Q_eff[(i - 1)*m + jj] for jj in 1:m);
  end for;
  // Total loss of the tubes from the estimate at the current flow (design friction scaled with the square of the flow and
  // gravity of the column with the design profile), not from the sum over the profile: in the ship the flow is set by the
  // network (header, turbine and bypass valves) and with the sum over the profile the whole profile entered a single
  // algebraic loop with the flow (compilation over 20 minutes). dp_attrito and dp_gravita of the profile remain as diagnostics.
  port_alimento.p = port_vapore.p + dp_stima + dp_gravita_nom;

  // Outlet: the first-order lag represents the renewal time of the tubes (about 18 s at nominal)
  if usaRitardo then
    der(h_uscita) = (h[N + 1] - h_uscita)/tau;
  else
    h_uscita = h[N + 1];
  end if;
  port_vapore.h_outflow = h_uscita;
  port_alimento.h_outflow = h[1];

  // Summary quantities
  Q_secondario = sum(Q_eff);
  T_vapore = Medium.temperature_phX(p_out, h_uscita, Medium.X_default);
  surriscaldamento = T_vapore - sat_out.Tsat;
  x_uscita = (h_uscita - Medium.bubbleEnthalpy(sat_out))/(Medium.dewEnthalpy(sat_out) - Medium.bubbleEnthalpy(sat_out));
  M_secondario = M_tubi;
  U_secondario = sum(rho_f[j]*h[j] - p_j[j] for j in 1:N)*A*dL;
  m_vapore_uscita = m_flow;
  h_vapore_uscita = h_uscita;
  annotation (Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{30,70},{90,-70}}, lineColor={232,243,255}, fillColor={232,243,255}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{32,35},{88,-35}}, textColor={0,0,0}, textString="quasi-static\nmarch\n(equations)"),
      Line(points={{0,-90},{0,-80},{60,-80},{60,-70}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{60,70},{60,80},{0,80},{0,90}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{30,0},{22,0}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash)}),
    Documentation(info="<html>
<p>Once-through SG module with a <b>quasi-static secondary</b> (simplification G1, decision of 2026-10-01): the fluid
in the tubes has no states. At every instant the enthalpy profile along the tube is obtained by marching from the bottom over
<code>N = n m</code> sub-nodes, with the same correlations as <code>Pipe</code> (Chen, Groeneveld, Dittus-Boelter, Friedel,
Ito); the wall (<code>PlaneWall</code> with n nodes, about 8 MJ/K against about 1.6 MJ/K of the fluid) stays dynamic and carries
the thermal storage. The flow is the same at inlet and outlet (no mass storage); the outlet enthalpy has a
first-order lag with the renewal time of the tubes <code>tau = M/m</code> (about 18 s at nominal).</p>
<p>The mass and energy storage of the fluid is lost (start-up from full tubes, inventory in the transients, G-08), as is
the dynamics of the natural circulation of the PRHRS (G-11): A-SG-12. The secondary generates no phase events and no stiff
states, and the sub-nodes add no columns to the Jacobian.</p>
</html>"));
end HelicalSteamGeneratorQS;
