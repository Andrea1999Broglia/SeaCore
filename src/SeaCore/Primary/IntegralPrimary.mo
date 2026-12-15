within SeaCore.Primary;
model IntegralPrimary
  "Integral primary (iPWR): core, chimney, upper plenum, shell side of 2 SG modules, canned-motor pumps, downcomer, pressurizer in the head"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Coolant medium" annotation (choicesAllMatching=true);

  parameter SeaCore.Primary.Data.IntegralPrimary dp = SeaCore.Primary.Data.IntegralPrimary()
    "Data of the integral primary";
  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator dgv =
    SeaCore.SteamGenerator.Data.HelicalSteamGenerator() "Data of the SG modules (shell side)";
  parameter SeaCore.Reactor.Data.Core dn = SeaCore.Reactor.Data.Core() "Core data";
  parameter Real n_start(unit="1") = 1 "Initial relative fission power";
  parameter Real z_barre_start(unit="1") = 0.5 "Initial rod withdrawal";
  parameter Real portata_min(unit="1") = 0.85 "Scram threshold for low core flow";
  parameter SeaCore.ThermalHydraulics.Types.HeatTransferModel scambioGV=
    SeaCore.ThermalHydraulics.Types.HeatTransferModel.Ideale
    "Heat transfer on the SG shell: Ideale with GVIdeale, DittusBoelter with GeneratoreVaporeElicoidale" annotation (Evaluate=true);
  parameter Boolean pompeRegime = true "true: pumps at steady state at the start; false: speed w_pompe_start"
    annotation (Evaluate=true);
  parameter SI.AngularVelocity w_pompe_start[dp.nPompe] = fill(dp.w_pompa, dp.nPompe)
    "Initial pump speeds (if not at steady state)";
  parameter SI.MassFlowRate m_flow_start = dp.m_flow_nom "Initial core flow (guess)";
  parameter Boolean pressioneRelativaGV = true
    "Relative pressure states in the SG sectors (Tubo.pressioneRelativa): in roll with the pumps stopped the sector
    flow reverses and with absolute states the solver stalls (Δp of a few Pa per node)" annotation (Evaluate=true);
  parameter Real m_flow_small_rel(unit="1") = 0.01
    "Regularisation of the pipes around zero flow, relative to the nominal one (flow reversal)";

  final parameter Integer nGV = dp.nNodi_gv "Nodes of the primary side of a sector";
  final parameter Integer nPs = div(dp.nPompe, 2) "Pumps per sector";
  final parameter Real lato[2] = {1, -1} "Sector 1 to port (y > 0), sector 2 to starboard";

  // Interfaces
  Modelica.Blocks.Interfaces.BooleanInput pompa_accesa[dp.nPompe]
    "Power supply of the pumps (the first nPompe/2 in sector 1, the others in sector 2)"
    annotation (Placement(transformation(extent={{-120,-90},{-100,-70}})));
  Modelica.Blocks.Interfaces.RealInput z_cmd(unit="1") "Commanded rod withdrawal"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.BooleanInput scram_manuale "Manual scram"
    annotation (Placement(transformation(extent={{-120,-50},{-100,-30}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_gv1[nGV]
    "Shell of SG module 1: node 1 at the top (primary inlet), node nGV at the bottom"
    annotation (Placement(transformation(extent={{90,30},{110,50}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_gv2[nGV] "Shell of SG module 2 (as module 1)"
    annotation (Placement(transformation(extent={{90,-50},{110,-30}})));
  Modelica.Blocks.Interfaces.RealInput Q_riscaldatori(unit="W") "Pressurizer heaters"
    annotation (Placement(transformation(extent={{-120,70},{-100,90}})));
  Modelica.Blocks.Interfaces.RealInput apertura_spray(unit="1") "Opening of the spray valve (0..1)"
    annotation (Placement(transformation(extent={{-120,30},{-100,50}})));

  // Vessel: lower plenum -> core -> chimney -> upper plenum
  SeaCore.ThermalHydraulics.Volume plenumInf(redeclare package Medium = Medium, nPorts=2,
    V=dp.V_plenum_inf, r=dp.r_plenum_inf, r_porte={dp.r_plenum_inf, dn.r_ingresso},
    p_start=dp.p_nom + 0.07e6, T_start=dp.T_fredda);
  SeaCore.Reactor.Core nocciolo(redeclare package Medium = Medium, dn=dn, n_start=n_start,
    z_barre_start=z_barre_start, portata_min=portata_min);
  SeaCore.ThermalHydraulics.Pipe camino(redeclare package Medium = Medium, nNodi=2,
    r_a=dn.r_uscita, r_b={0, 0, dp.z_camino}, A=dp.A_camino,
    dp_nom=dp.dp_camino, m_flow_nom=dp.m_flow_nom, m_flow_small=m_flow_small_rel*dp.m_flow_nom,
    p_a_start=dp.p_nom + 0.08e6, p_b_start=dp.p_nom, T_start=dp.T_calda, m_flow_start=m_flow_start)
    "Chimney (riser): gives the buoyancy head of natural circulation";
  SeaCore.ThermalHydraulics.Volume plenumSup(redeclare package Medium = Medium, nPorts=4,
    V=dp.V_plenum_sup, m_flow_small=m_flow_small_rel*dp.m_flow_settore, r={0, 0, dp.z_camino},
    r_porte={{0, 0, dp.z_camino}, {0, dp.y_gv, dp.z_gv_alto}, {0, -dp.y_gv, dp.z_gv_alto}, {0, 0, dp.z_camino}},
    p_start=dp.p_nom + 0.01e6, T_start=dp.T_calda) "Upper plenum under the head";

  // Pressurizer in the head, separated from the upper plenum by a perforated plate (no surge line)
  SeaCore.ThermalHydraulics.Pipe piastra(redeclare package Medium = Medium,
    r_a={0, 0, dp.z_camino}, r_b=dp.r_prz_fondo, A=dp.A_piastra,
    dp_nom=dp.dp_piastra, m_flow_nom=dp.m_flow_surge, m_flow_small=0.02*dp.m_flow_surge, pressioneRelativa=true,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione,
    p_a_start=dp.p_nom + 0.01e6, T_start=dp.T_calda)
    "Holes of the plate between upper plenum and pressurizer: nearly stagnant branch, relative pressure states and
    m_flow_small = 0.02*m_flow_surge (TERMOIDRAULICA.md §6)";
  Modelica.Fluid.Valves.ValveIncompressible valvolaSpray(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=dp.Kv_spray, dp_nominal=1.5e5, m_flow_nominal=10)
    "Spray from the pump discharge (head 150 kPa)";
  replaceable SeaCore.Primary.Components.Pressurizer pressurizzatore(redeclare package Medium = Medium,
    V=dp.V_prz, A=dp.A_prz, r_fondo=dp.r_prz_fondo, Q_perdite=dp.Q_perdite_prz, m_flow_small=0.1*dp.m_flow_surge,
    p_start=dp.p_nom, livello_start=dp.livello_prz)
    constrainedby SeaCore.Primary.Components.PressurizerInterface
    "Pressurizer in the head: two regions with IF97 (default) or linearised (PressurizzatoreLineare)";

  // SG sectors (shell side, from top to bottom), suction, pumps
  SeaCore.ThermalHydraulics.Pipe gv[2](redeclare each package Medium = Medium, each nNodi=nGV,
    r_a={{0, lato[k]*dp.y_gv, dp.z_gv_alto} for k in 1:2}, r_b={{0, lato[k]*dp.y_gv, dp.z_gv_basso} for k in 1:2},
    each A=dgv.A_primario, each D_h=dgv.D_h_primario, each A_scambio=dgv.A_parete, each scambio=scambioGV,
    each n_Pr=0.3, each pressioneRelativa=pressioneRelativaGV, each dp_nom=dgv.dp_primario, each m_flow_nom=dp.m_flow_settore,
    each m_flow_small=m_flow_small_rel*dp.m_flow_settore, each p_a_start=dp.p_nom, each p_b_start=dp.p_nom + 0.01e6,
    each T_start=(dp.T_calda + dp.T_fredda)/2, each m_flow_start=m_flow_start/2) "Shell side of the two SG modules";
  SeaCore.ThermalHydraulics.Pipe aspirazione[2](redeclare each package Medium = Medium,
    r_a={{0, lato[k]*dp.y_gv, dp.z_gv_basso} for k in 1:2}, r_b={{0, lato[k]*dp.y_gv, dp.z_pompe} for k in 1:2},
    each A=dp.A_aspirazione, each dp_nom=dp.dp_aspirazione, each m_flow_nom=dp.m_flow_settore,
    each m_flow_small=m_flow_small_rel*dp.m_flow_settore, each p_a_start=dp.p_nom + 0.01e6,
    each T_start=dp.T_fredda, each m_flow_start=m_flow_start/2) "From the bottom of the bundle to the pump suction";
  SeaCore.ThermalHydraulics.Volume collettoreAsp[2](redeclare each package Medium = Medium, each nPorts=1 + nPs,
    each V=dp.V_aspirazione, each m_flow_small=m_flow_small_rel*dp.m_flow_pompa, r={{0, lato[k]*dp.y_gv, dp.z_pompe} for k in 1:2},
    each p_start=dp.p_nom + 0.01e6, each T_start=dp.T_fredda) "Suction of the pumps of a sector";
  SeaCore.ThermalHydraulics.Pump pompa[dp.nPompe](redeclare each package Medium = Medium,
    each m_flow_nom=dp.m_flow_pompa, each dp_nom=dp.dp_pompa, each w_nom=dp.w_pompa, each J=dp.J_pompa,
    each eta_nom=dp.eta_pompa, each d_nom=Medium.density_pTX(dp.p_nom, dp.T_fredda, Medium.X_default),
    each m_flow_start=m_flow_start/dp.nPompe, each nu_small=m_flow_small_rel,
    each inizializzazione=if pompeRegime then SeaCore.ThermalHydraulics.Types.Initialization.Regime
      else SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart, w_start=w_pompe_start)
    "Canned-motor pumps";
  SeaCore.Primary.Components.SimpleInductionMotor motore[dp.nPompe](each w_nom=dp.w_pompa,
    each tau_nom=pompa[1].tau_nom, each s_nom=dp.s_motore);

  // Discharge, downcomer
  SeaCore.ThermalHydraulics.Volume collettoreMand(redeclare package Medium = Medium, nPorts=dp.nPompe + 2,
    V=dp.V_mandata, m_flow_small=m_flow_small_rel*dp.m_flow_pompa, r={0, 0, dp.z_pompe}, p_start=dp.p_nom + 0.16e6, T_start=dp.T_fredda)
    "Pump discharge, top of the downcomer";
  SeaCore.ThermalHydraulics.Pipe downcomer(redeclare package Medium = Medium, nNodi=2,
    r_a={0, 0, dp.z_pompe}, r_b=dp.r_plenum_inf, A=dp.A_downcomer,
    dp_nom=dp.dp_downcomer, m_flow_nom=dp.m_flow_nom, m_flow_small=m_flow_small_rel*dp.m_flow_nom,
    p_a_start=dp.p_nom + 0.16e6, p_b_start=dp.p_nom + 0.17e6, T_start=dp.T_fredda, m_flow_start=m_flow_start);

  // Diagnostics
  SI.Power P_termica = nocciolo.P_termica "Reactor thermal power";
  SI.HeatFlowRate Q_gv[2] = {-gv[k].Q_tot for k in 1:2} "Power given to the SG modules";
  SI.Power W_pompe = sum(pompa.W_albero) "Pump power given to the fluid";
  SI.MassFlowRate m_flow_gv[2] = {gv[k].m_flow[1] for k in 1:2} "Flows of the SG sectors (positive downwards)";
  SI.MassFlowRate m_flow_nocciolo = camino.m_flow[1] "Core flow (at the chimney inlet)";
  SI.MassFlowRate w_surge = pressurizzatore.w_surge "Surge flow (positive towards the pressurizer)";
  SI.AbsolutePressure p_prz = pressurizzatore.p "Pressurizer pressure";
  SI.Mass M_vessel = plenumInf.M + sum(nocciolo.refrigerante.M) + sum(camino.M) + plenumSup.M
    + sum(gv[1].M) + sum(gv[2].M) + sum(aspirazione[1].M) + sum(aspirazione[2].M) + sum(collettoreAsp.M)
    + collettoreMand.M + sum(downcomer.M) "Coolant mass in the circuit (pressurizer and plate excluded)";
  SI.Mass M_totale = M_vessel + sum(piastra.M) + pressurizzatore.M_tot "Total coolant mass";

equation
  connect(downcomer.port_b, plenumInf.ports[1]);
  connect(plenumInf.ports[2], nocciolo.port_a);
  connect(nocciolo.port_b, camino.port_a);
  connect(camino.port_b, plenumSup.ports[1]);
  connect(plenumSup.ports[4], piastra.port_a);
  connect(piastra.port_b, pressurizzatore.port_surge);
  connect(collettoreMand.ports[dp.nPompe + 2], valvolaSpray.port_a);
  connect(valvolaSpray.port_b, pressurizzatore.port_spray);
  connect(apertura_spray, valvolaSpray.opening);
  connect(Q_riscaldatori, pressurizzatore.Q_riscaldatori);
  for k in 1:2 loop
    connect(plenumSup.ports[1 + k], gv[k].port_a);
    connect(gv[k].port_b, aspirazione[k].port_a);
    connect(aspirazione[k].port_b, collettoreAsp[k].ports[1]);
    for j in 1:nPs loop
      connect(collettoreAsp[k].ports[1 + j], pompa[(k - 1)*nPs + j].port_a);
      connect(pompa[(k - 1)*nPs + j].port_b, collettoreMand.ports[(k - 1)*nPs + j]);
    end for;
  end for;
  connect(collettoreMand.ports[dp.nPompe + 1], downcomer.port_a);
  for i in 1:dp.nPompe loop
    connect(motore[i].flange, pompa[i].flange);
    connect(pompa_accesa[i], motore[i].acceso);
  end for;
  connect(heatPorts_gv1, gv[1].heatPorts);
  connect(heatPorts_gv2, gv[2].heatPorts);
  connect(z_cmd, nocciolo.z_cmd);
  connect(scram_manuale, nocciolo.scram_manuale);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-80,98},{80,-98}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.Solid, radius=70),
      Rectangle(extent={{-72,92},{72,-92}}, lineColor={0,0,0}, fillColor={225,238,255}, fillPattern=FillPattern.Solid, radius=64),
      Rectangle(extent={{-40,88},{40,64}}, lineColor={0,0,0}, fillColor={170,213,255}, fillPattern=FillPattern.Solid, radius=12),
      Line(points={{-38,74},{38,74}}, color={0,127,255}, thickness=0.5),
      Line(points={{-34,-30},{-22,0},{-22,52}}, color={0,0,0}, thickness=0.5),
      Line(points={{34,-30},{22,0},{22,52}}, color={0,0,0}, thickness=0.5),
      Line(points={{-66,-10},{-28,-5.33333},{-28,-0.666667},{-66,4},{-66,8.66667},{-28,13.3333},{-28,18},{-66,22.6667},{-66,27.3333},{-28,32},{-28,36.6667},{-66,41.3333},{-66,46}}, color={191,0,0}, thickness=0.75),
      Line(points={{28,-10},{66,-5.33333},{66,-0.666667},{28,4},{28,8.66667},{66,13.3333},{66,18},{28,22.6667},{28,27.3333},{66,32},{66,36.6667},{28,41.3333},{28,46}}, color={191,0,0}, thickness=0.75),
      Rectangle(extent={{-34,-30},{34,-78}}, lineColor={0,0,0}, fillColor={255,235,200}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-29,-32},{-23,-76}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-15,-32},{-9,-76}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-1,-32},{5,-76}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{13,-32},{19,-76}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{24,-32},{30,-76}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Line(points={{0,-24},{0,48}}, color={191,0,0}, thickness=1, arrow={Arrow.None,Arrow.Filled}),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Integral PWR: the whole primary in one vessel, without legs. Path: lower plenum → core → chimney →
upper plenum → shell side of the two once-through SG modules (sectors at y = ±y_gv, primary flowing downwards,
in counter-flow with the secondary in the tubes) → suction → canned-motor pumps (nPompe/2 per sector, in
parallel) → discharge header → downcomer → lower plenum. The two-region pressurizer sits in the head,
above the upper plenum, connected through the holes of a plate (nearly stagnant branch, regularised below
0.02*m_flow_surge, with relative pressure states) instead of a surge line; the spray comes from the pump discharge.
It sets the pressure level of the closed circuit.</p>
<p>With <code>scambioGV = Ideale</code> the <code>heatPorts_gv</code> go to an ideal sink (<code>IdealSG</code>);
with <code>DittusBoelter</code> to the wall of <code>SteamGenerator.HelicalSteamGenerator</code>, connecting node
i of the shell to node nGV + 1 - i of the module (counter-flow).</p>
<p><code>inner SeaCore.Environment.ShipMotion nave</code> and <code>inner Modelica.Fluid.System system</code> are required.</p>
</html>"));
end IntegralPrimary;
