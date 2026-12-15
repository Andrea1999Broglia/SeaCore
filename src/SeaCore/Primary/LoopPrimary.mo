within SeaCore.Primary;
model LoopPrimary "Complete primary circuit: vessel with core, 2 loops, surge line and pressurizer"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Coolant medium" annotation (choicesAllMatching=true);

  parameter SeaCore.Primary.Data.LoopPrimary dp = SeaCore.Primary.Data.LoopPrimary() "Primary data";
  parameter SeaCore.Reactor.Data.Core dn = SeaCore.Reactor.Data.Core() "Core data";
  parameter Real n_start(unit="1") = 1 "Initial relative fission power";
  parameter Real z_barre_start(unit="1") = 0.5 "Initial rod withdrawal";
  parameter Real portata_min(unit="1") = 0.85 "Scram threshold for low core flow";
  parameter SeaCore.ThermalHydraulics.Types.HeatTransferModel scambioGV=
    SeaCore.ThermalHydraulics.Types.HeatTransferModel.Ideale
    "Heat transfer in the SG tubes: Ideale with GVIdeale, DittusBoelter with GeneratoreVapore" annotation (Evaluate=true);
  parameter Boolean pompeRegime = true "true: pumps at steady state at the start; false: speed w_pompe_start"
    annotation (Evaluate=true);
  parameter SI.AngularVelocity w_pompe_start[2] = {dp.w_pompa, dp.w_pompa} "Initial pump speeds (if not at steady state)";
  parameter SI.MassFlowRate m_flow_start[2] = {dp.m_flow_anello, dp.m_flow_anello} "Initial loop flows (guess)";

  final parameter Integer nGV = dp.nNodi_gv;

  // Interfaces
  Modelica.Blocks.Interfaces.BooleanInput pompa_accesa[2] "Power supply of the pumps of the two loops"
    annotation (Placement(transformation(extent={{-120,-90},{-100,-70}})));
  Modelica.Blocks.Interfaces.RealInput z_cmd(unit="1") "Commanded rod withdrawal"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.BooleanInput scram_manuale "Manual scram"
    annotation (Placement(transformation(extent={{-120,-50},{-100,-30}})));
  Modelica.Blocks.Interfaces.RealInput Q_riscaldatori(unit="W") "Pressurizer heaters"
    annotation (Placement(transformation(extent={{-120,70},{-100,90}})));
  Modelica.Blocks.Interfaces.RealInput apertura_spray(unit="1") "Opening of the spray valve (0..1)"
    annotation (Placement(transformation(extent={{-120,30},{-100,50}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_gv1[2*nGV] "SG tubes of loop 1"
    annotation (Placement(transformation(extent={{90,30},{110,50}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_gv2[2*nGV] "SG tubes of loop 2"
    annotation (Placement(transformation(extent={{90,-50},{110,-30}})));

  // Vessel
  SeaCore.ThermalHydraulics.Volume anelloIngresso(redeclare package Medium = Medium, nPorts=4,
    V=dp.V_anello_ingresso, r={0, 0, dp.z_ugelli},
    r_porte={{0, dp.y_ugelli, dp.z_ugelli}, {0, -dp.y_ugelli, dp.z_ugelli}, {0, 0, dp.z_ugelli}, {0, dp.y_ugelli, dp.z_ugelli}},
    p_start=dp.p_nom + 0.17e6, T_start=dp.T_fredda) "Collects the two cold legs";
  SeaCore.ThermalHydraulics.Pipe downcomer(redeclare package Medium = Medium,
    r_a={0, 0, dp.z_ugelli}, r_b=dp.r_downcomer_basso, A=dp.A_downcomer,
    dp_nom=dp.dp_downcomer, m_flow_nom=2*dp.m_flow_anello,
    p_a_start=dp.p_nom + 0.17e6, T_start=dp.T_fredda, m_flow_start=sum(m_flow_start));
  SeaCore.ThermalHydraulics.Volume plenumInf(redeclare package Medium = Medium, nPorts=2,
    V=dp.V_plenum_inf, r=dp.r_plenum_inf, r_porte={dp.r_downcomer_basso, dn.r_ingresso},
    p_start=dp.p_nom + 0.14e6, T_start=dp.T_fredda);
  SeaCore.Reactor.Core nocciolo(redeclare package Medium = Medium, dn=dn, n_start=n_start,
    z_barre_start=z_barre_start, portata_min=portata_min);
  SeaCore.ThermalHydraulics.Volume plenumSup(redeclare package Medium = Medium, nPorts=3,
    V=dp.V_plenum_sup, r=dp.r_plenum_sup,
    r_porte={dn.r_uscita, {0, dp.y_ugelli, dp.z_ugelli}, {0, -dp.y_ugelli, dp.z_ugelli}},
    p_start=dp.p_nom + 0.06e6, T_start=dp.T_calda);

  // Loops
  SeaCore.Primary.Components.Loop anello1(redeclare package Medium = Medium, dp=dp, lato=1,
    pompaRegime=pompeRegime, w_pompa_start=w_pompe_start[1], m_flow_start=m_flow_start[1], scambioGV=scambioGV);
  SeaCore.Primary.Components.Loop anello2(redeclare package Medium = Medium, dp=dp, lato=-1,
    pompaRegime=pompeRegime, w_pompa_start=w_pompe_start[2], m_flow_start=m_flow_start[2], scambioGV=scambioGV);

  // Pressurizer
  SeaCore.ThermalHydraulics.Pipe surgeLine(redeclare package Medium = Medium,
    r_a=dp.r_giunzione, r_b=dp.r_prz_fondo, L=dp.L_surge, A=dp.A_surge,
    dp_nom=dp.dp_surge, m_flow_nom=dp.m_flow_surge, m_flow_small=0.1*dp.m_flow_surge,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione,
    p_a_start=dp.p_nom + 0.03e6, T_start=dp.T_calda)
    "Nearly stagnant branch: m_flow_small = 0.1*m_flow_nom (pressure equalisation in a few ms)";
  Modelica.Fluid.Valves.ValveIncompressible valvolaSpray(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=dp.Kv_spray, dp_nominal=2.5e5, m_flow_nominal=10)
    "Spray from the pump discharge (inlet annulus of the vessel)";
  SeaCore.Primary.Components.Pressurizer pressurizzatore(redeclare package Medium = Medium,
    V=dp.V_prz, A=dp.A_prz, r_fondo=dp.r_prz_fondo, Q_perdite=dp.Q_perdite_prz, m_flow_small=0.1*dp.m_flow_surge,
    p_start=dp.p_nom, livello_start=dp.livello_prz);

  // Diagnostics
  SI.Power P_termica = nocciolo.P_termica "Reactor thermal power";
  SI.HeatFlowRate Q_gv[2] = {anello1.Q_gv, anello2.Q_gv} "Power given to the SGs";
  SI.Power W_pompe[2] = {anello1.pompa.W_albero, anello2.pompa.W_albero} "Pump power given to the fluid";
  SI.MassFlowRate m_flow_anelli[2] = {anello1.m_flow, anello2.m_flow} "Loop flows";
  SI.AbsolutePressure p_prz = pressurizzatore.p "Pressurizer pressure";
  SI.Mass M_totale = anelloIngresso.M + sum(downcomer.M) + plenumInf.M + sum(nocciolo.refrigerante.M)
    + plenumSup.M + sum(surgeLine.M) + pressurizzatore.M_tot
    + sum(anello1.gambaCalda1.M) + anello1.giunzione.M + sum(anello1.gambaCalda2.M) + sum(anello1.gvSalita.M)
    + sum(anello1.gvDiscesa.M) + sum(anello1.gambaFredda1.M) + sum(anello1.gambaFredda2.M)
    + sum(anello2.gambaCalda1.M) + anello2.giunzione.M + sum(anello2.gambaCalda2.M) + sum(anello2.gvSalita.M)
    + sum(anello2.gvDiscesa.M) + sum(anello2.gambaFredda1.M) + sum(anello2.gambaFredda2.M)
    "Total coolant mass (pressurizer included)";

equation
  // Vessel
  connect(anello1.port_b, anelloIngresso.ports[1]);
  connect(anello2.port_b, anelloIngresso.ports[2]);
  connect(anelloIngresso.ports[3], downcomer.port_a);
  connect(downcomer.port_b, plenumInf.ports[1]);
  connect(plenumInf.ports[2], nocciolo.port_a);
  connect(nocciolo.port_b, plenumSup.ports[1]);
  connect(plenumSup.ports[2], anello1.port_a);
  connect(plenumSup.ports[3], anello2.port_a);
  // Pressurizer on the hot leg of loop 1
  connect(anello1.port_surge, surgeLine.port_a);
  connect(surgeLine.port_b, pressurizzatore.port_surge);
  connect(anelloIngresso.ports[4], valvolaSpray.port_a);
  connect(valvolaSpray.port_b, pressurizzatore.port_spray);
  connect(apertura_spray, valvolaSpray.opening);
  connect(Q_riscaldatori, pressurizzatore.Q_riscaldatori);
  // Commands and SGs
  connect(pompa_accesa[1], anello1.pompa_accesa);
  connect(pompa_accesa[2], anello2.pompa_accesa);
  connect(z_cmd, nocciolo.z_cmd);
  connect(scram_manuale, nocciolo.scram_manuale);
  connect(heatPorts_gv1, anello1.heatPorts_gv);
  connect(heatPorts_gv2, anello2.heatPorts_gv);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-32,60},{32,-70}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.Solid, radius=28),
      Rectangle(extent={{-26,54},{26,-64}}, lineColor={0,0,0}, fillColor={225,238,255}, fillPattern=FillPattern.Solid, radius=22),
      Rectangle(extent={{-19,-8},{-14,-48}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-9,-8},{-4,-48}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{1,-8},{6,-48}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{11,-8},{16,-48}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-92,80},{-62,-20}}, lineColor={0,0,0}, fillColor={225,238,255}, fillPattern=FillPattern.Solid, radius=14),
      Line(points={{-32,25},{-70,25},{-70,50}}, color={191,0,0}, thickness=1),
      Line(points={{-84,50},{-84,-50},{-32,-50}}, color={0,127,255}, thickness=1),
      Ellipse(extent={{-68,-40},{-48,-60}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{62,80},{92,-20}}, lineColor={0,0,0}, fillColor={225,238,255}, fillPattern=FillPattern.Solid, radius=14),
      Line(points={{32,25},{70,25},{70,50}}, color={191,0,0}, thickness=1),
      Line(points={{84,50},{84,-50},{32,-50}}, color={0,127,255}, thickness=1),
      Ellipse(extent={{48,-40},{68,-60}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Vessel: inlet annulus (collects the cold legs) → downcomer → lower plenum → core →
upper plenum → the two loops. The pressurizer is connected by the surge line (nearly stagnant branch,
regularised below 0.1*m_flow_surge) to the junction on the hot leg of loop 1 and sets the pressure level
of the closed circuit. The SG tubes expose their heat ports towards the secondary side.</p>
<p><code>inner SeaCore.Environment.ShipMotion nave</code> and <code>inner Modelica.Fluid.System system</code> are required.</p>
</html>"));
end LoopPrimary;
