within SeaCoreTP.Primary;
model LoopPrimary
  "Two-loop primary on ThermoPower and TANDEM: vessel with the TANDEM core, SeaCore loops, surge line and pressurizer"
  import Modelica.Units.SI;
  import Modelica.Constants.pi;
  import ThermoPower.Choices.Flow1D.FFtypes;
  import ThermoPower.Choices.Flow1D.HCtypes;
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Coolant medium";
  outer ThermoPower.System system "ThermoPower system object"
    annotation (Placement(transformation(extent={{-209,191},{-191,209}})));
  outer SeaCore.Environment.ShipMotion nave "Ship motion and effective gravity"
    annotation (Placement(transformation(extent={{-179,191},{-161,209}})));

  // SeaCore data and options (the same as SeaCore.Primary.LoopPrimary)
  parameter SeaCore.Primary.Data.LoopPrimary dp = SeaCore.Primary.Data.LoopPrimary() "Primary data";
  parameter SeaCore.Reactor.Data.Core dn = SeaCore.Reactor.Data.Core() "Core data";
  parameter Real n_start(unit="1") = 1 "Initial relative fission power";
  parameter Real z_barre_start(unit="1") = 0.5 "Initial rod withdrawal";
  parameter Real portata_min(unit="1") = 0.85 "Scram threshold for low core flow";
  parameter SeaCore.ThermalHydraulics.Types.HeatTransferModel scambioGV=
    SeaCore.ThermalHydraulics.Types.HeatTransferModel.Ideale
    "Heat transfer in the SG tubes: Ideale with IdealSG, DittusBoelter with UTubeSteamGenerator" annotation (Evaluate=true);
  parameter Boolean pompeRegime = true "true: pumps at steady state at the start; false: speed w_pompe_start"
    annotation (Evaluate=true);
  parameter SI.AngularVelocity w_pompe_start[2] = {dp.w_pompa, dp.w_pompa} "Initial pump speeds (if not at steady state)";
  parameter SI.MassFlowRate m_flow_start[2] = {dp.m_flow_anello, dp.m_flow_anello} "Initial loop flows (guess)";

  final parameter Integer nGV = dp.nNodi_gv;
  final parameter SI.Density rho_fredda = Medium.density_pT(dp.p_nom, dp.T_fredda);
  final parameter SI.SpecificEnthalpy h_calda = Medium.specificEnthalpy_pT(dp.p_nom, dp.T_calda);
  final parameter SI.SpecificEnthalpy h_fredda = Medium.specificEnthalpy_pT(dp.p_nom, dp.T_fredda);

  // Interfaces
  Modelica.Blocks.Interfaces.BooleanInput pompa_accesa[2] "Power supply of the pumps of the two loops"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=90, origin={0,-210}), iconTransformation(extent={{-120,-90},{-100,-70}})));
  Modelica.Blocks.Interfaces.RealInput z_cmd(unit="1") "Commanded rod withdrawal"
    annotation (Placement(transformation(extent={{-240,-64.4},{-220,-44.4}}), iconTransformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.BooleanInput scram_manuale "Manual scram"
    annotation (Placement(transformation(extent={{-240,-85.2},{-220,-65.2}}), iconTransformation(extent={{-120,-50},{-100,-30}})));
  Modelica.Blocks.Interfaces.RealInput Q_riscaldatori(unit="W") "Pressurizer heaters"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=180, origin={230,134}), iconTransformation(extent={{-120,70},{-100,90}})));
  Modelica.Blocks.Interfaces.RealInput apertura_spray(unit="1") "Opening of the spray valve (0..1)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={25,230}), iconTransformation(extent={{-120,30},{-100,50}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_gv1[2*nGV] "SG tubes of loop 1"
    annotation (Placement(transformation(extent={{210,10},{230,30}}), iconTransformation(extent={{90,30},{110,50}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_gv2[2*nGV] "SG tubes of loop 2"
    annotation (Placement(transformation(extent={{-230,10},{-210,30}}), iconTransformation(extent={{90,-50},{110,-30}})));

  // Vessel (the net flow of every flange never reverses): ThermoPower headers and downcomer, TANDEM core
  SeaCoreTP.ThermalHydraulics.ShipHeader anelloIngresso(redeclare package Medium = Medium, nPorts=4,
    V=dp.V_anello_ingresso, r={0, 0, dp.z_ugelli},
    r_porte={{0, dp.y_ugelli, dp.z_ugelli}, {0, -dp.y_ugelli, dp.z_ugelli}, {0, 0, dp.z_ugelli}, {0, dp.y_ugelli, dp.z_ugelli}},
    ingresso={true, true, false, false}, pstart=dp.p_nom + 0.17e6, hstart=h_fredda)
    "Collects the two cold legs: ThermoPower Header; with one loop reversed its water comes from the other cold leg through
    the shared inlet flange (A-TP-TH-03)"
    annotation (Placement(transformation(extent={{34,-4},{56,18}})));
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV downcomer(redeclare package Medium = Medium,
    r_a={0, 0, dp.z_ugelli}, r_b=dp.r_downcomer_basso, tubo(N=3, HydraulicCapacitance=HCtypes.Middle,
      L=dp.z_ugelli - dp.r_downcomer_basso[3], A=dp.A_downcomer, omega=pi*sqrt(4*dp.A_downcomer/pi),
      Dhyd=sqrt(4*dp.A_downcomer/pi), wnom=2*dp.m_flow_anello, FFtype=FFtypes.OpPoint, dpnom=dp.dp_downcomer,
      rhonom=rho_fredda, pstart=dp.p_nom + 0.17e6, hstartin=h_fredda, hstartout=h_fredda)) "Downcomer"
    annotation (Placement(transformation(extent={{-30,-12},{30,12}}, rotation=-90, origin={45,-75})));
  SeaCoreTP.ThermalHydraulics.ShipHeader plenumInf(redeclare package Medium = Medium, nPorts=2,
    V=dp.V_plenum_inf, r=dp.r_plenum_inf, r_porte={dp.r_downcomer_basso, dn.r_ingresso}, ingresso={true, false},
    pstart=dp.p_nom + 0.14e6, hstart=h_fredda) "Lower plenum"
    annotation (Placement(transformation(extent={{-11,-11},{11,11}}, rotation=90, origin={-11,-140})));
  SeaCoreTP.Reactor.Core nocciolo(redeclare package Medium = Medium, dn=dn, n_start=n_start,
    z_barre_start=z_barre_start, portata_min=portata_min, pressioneInizialeLibera=false,
    canale(tubo(HydraulicCapacitance=HCtypes.Middle)))
    "TANDEM core with the SeaCore features (F2); the channel lies between two headers, so its pressure state is in the
    middle (A-TP-NUM-05)"
    annotation (Placement(transformation(extent={{-22,-96},{22,-44}})));
  SeaCoreTP.ThermalHydraulics.ShipHeader plenumSup(redeclare package Medium = Medium, nPorts=3,
    V=dp.V_plenum_sup, r=dp.r_plenum_sup,
    r_porte={dn.r_uscita, {0, dp.y_ugelli, dp.z_ugelli}, {0, -dp.y_ugelli, dp.z_ugelli}}, ingresso={true, false, false},
    pstart=dp.p_nom + 0.06e6, hstart=h_calda) "Upper plenum"
    annotation (Placement(transformation(extent={{-11,44},{11,66}})));

  // Loops: the flow reverses in the loop with the stopped pump, so they are the SeaCore ones (TP-D-12, TP-D-13)
  SeaCore.Primary.Components.Loop anello1(redeclare package Medium = Medium, dp=dp, lato=1,
    pompaRegime=pompeRegime, w_pompa_start=w_pompe_start[1], m_flow_start=m_flow_start[1], scambioGV=scambioGV)
    annotation (Placement(transformation(extent={{95,-20},{175,60}})));
  SeaCore.Primary.Components.Loop anello2(redeclare package Medium = Medium, dp=dp, lato=-1,
    pompaRegime=pompeRegime, w_pompa_start=w_pompe_start[2], m_flow_start=m_flow_start[2], scambioGV=scambioGV)
    annotation (Placement(transformation(extent={{-95,-20},{-175,60}})));

  // Pressurizer
  SeaCore.ThermalHydraulics.Pipe surgeLine(redeclare package Medium = Medium,
    r_a=dp.r_giunzione, r_b=dp.r_prz_fondo, L=dp.L_surge, A=dp.A_surge,
    dp_nom=dp.dp_surge, m_flow_nom=dp.m_flow_surge, m_flow_small=0.1*dp.m_flow_surge,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione,
    p_a_start=dp.p_nom + 0.03e6, T_start=dp.T_calda)
    "Nearly stagnant branch whose flow changes sign: SeaCore Pipe, as in SeaCore (TP-D-12)"
    annotation (Placement(transformation(extent={{-16,-10},{16,10}}, rotation=90, origin={135,95})));
  ThermoPower.Water.ValveLiq valvolaSpray(redeclare package Medium = Medium,
    CvData=ThermoPower.Choices.Valve.CvTypes.Kv, Kv=dp.Kv_spray, pnom=dp.p_nom + 2.5e5, dpnom=2.5e5, wnom=10,
    rhonom=rho_fredda, useThetaInput=true) "Spray from the pump discharge (inlet annulus of the vessel)"
    annotation (Placement(transformation(extent={{-9,-9},{9,9}}, rotation=90, origin={72,105})));
  SeaCore.Primary.Components.Pressurizer pressurizzatore(redeclare package Medium = Medium,
    V=dp.V_prz, A=dp.A_prz, r_fondo=dp.r_prz_fondo, Q_perdite=dp.Q_perdite_prz, m_flow_small=0.1*dp.m_flow_surge,
    p_start=dp.p_nom, livello_start=dp.livello_prz) "SeaCore two-region pressurizer (TP-D-11)"
    annotation (Placement(transformation(extent={{155,123},{115,177}})));

  // Diagnostics (SeaCore names)
  SI.Power P_termica = nocciolo.P_termica "Reactor thermal power";
  SI.HeatFlowRate Q_gv[2] = {anello1.Q_gv, anello2.Q_gv} "Power given to the SGs";
  SI.Power W_pompe[2] = {anello1.pompa.W_albero, anello2.pompa.W_albero} "Pump power given to the fluid";
  SI.MassFlowRate m_flow_anelli[2] = {anello1.m_flow, anello2.m_flow} "Loop flows";
  SI.AbsolutePressure p_prz = pressurizzatore.p "Pressurizer pressure";
  SI.Mass M_totale = anelloIngresso.collettore.M + downcomer.tubo.Mtot + plenumInf.collettore.M + nocciolo.canale.tubo.Mtot
    + plenumSup.collettore.M + sum(surgeLine.M) + pressurizzatore.M_tot
    + sum(anello1.gambaCalda1.M) + anello1.giunzione.M + sum(anello1.gambaCalda2.M) + sum(anello1.gvSalita.M)
    + sum(anello1.gvDiscesa.M) + sum(anello1.gambaFredda1.M) + sum(anello1.gambaFredda2.M)
    + sum(anello2.gambaCalda1.M) + anello2.giunzione.M + sum(anello2.gambaCalda2.M) + sum(anello2.gvSalita.M)
    + sum(anello2.gvDiscesa.M) + sum(anello2.gambaFredda1.M) + sum(anello2.gambaFredda2.M)
    "Total coolant mass (pressurizer included)";

equation
  // Vessel
  connect(anello1.port_b, anelloIngresso.ports[1])
    annotation (Line(points={{95,-4},{45,-4}}, color={0,127,255}, thickness=0.5));
  connect(anello2.port_b, anelloIngresso.ports[2])
    annotation (Line(points={{-95,-4},{45,-4}}, color={0,127,255}, thickness=0.5));
  connect(anelloIngresso.ports[3], downcomer.infl)
    annotation (Line(points={{45,-4},{45,-45}}, color={0,127,255}, thickness=0.5));
  connect(downcomer.outfl, plenumInf.ports[1])
    annotation (Line(points={{45,-105},{45,-140},{0,-140}}, color={0,127,255}, thickness=0.5));
  connect(plenumInf.ports[2], nocciolo.port_a)
    annotation (Line(points={{0,-140},{0,-96}}, color={0,127,255}, thickness=0.5));
  connect(nocciolo.port_b, plenumSup.ports[1])
    annotation (Line(points={{0,-44},{0,44}}, color={0,127,255}, thickness=0.5));
  connect(plenumSup.ports[2], anello1.port_a)
    annotation (Line(points={{0,44},{95,44}}, color={0,127,255}, thickness=0.5));
  connect(plenumSup.ports[3], anello2.port_a)
    annotation (Line(points={{0,44},{-95,44}}, color={0,127,255}, thickness=0.5));
  // Pressurizer on the hot leg of loop 1
  connect(anello1.port_surge, surgeLine.port_a)
    annotation (Line(points={{135,60},{135,79}}, color={0,127,255}, thickness=0.5));
  connect(surgeLine.port_b, pressurizzatore.port_surge)
    annotation (Line(points={{135,111},{135,123}}, color={0,127,255}, thickness=0.5));
  connect(anelloIngresso.ports[4], valvolaSpray.inlet)
    annotation (Line(points={{45,-4},{72,-4},{72,96}}, color={0,127,255}, thickness=0.5));
  connect(valvolaSpray.outlet, pressurizzatore.port_spray)
    annotation (Line(points={{72,114},{72,198},{135,198},{135,177}}, color={0,127,255}, thickness=0.5));
  connect(apertura_spray, valvolaSpray.theta)
    annotation (Line(points={{25,230},{25,105},{64.8,105}}, color={0,0,127}, thickness=0.25));
  connect(Q_riscaldatori, pressurizzatore.Q_riscaldatori)
    annotation (Line(points={{230,134},{193.5,134},{193.5,133.8},{157,133.8}}, color={0,0,127}, thickness=0.25));
  // Commands and SGs
  connect(pompa_accesa[1], anello1.pompa_accesa)
    annotation (Line(points={{0,-210},{0,-180},{127,-180},{127,-24}}, color={255,0,255}, thickness=0.25));
  connect(pompa_accesa[2], anello2.pompa_accesa)
    annotation (Line(points={{0,-210},{0,-180},{-127,-180},{-127,-24}}, color={255,0,255}, thickness=0.25));
  connect(z_cmd, nocciolo.z_cmd)
    annotation (Line(points={{-230,-54.4},{-24.2,-54.4}}, color={0,0,127}, thickness=0.25));
  connect(scram_manuale, nocciolo.scram_manuale)
    annotation (Line(points={{-230,-75.2},{-24.2,-75.2}}, color={255,0,255}, thickness=0.25));
  connect(heatPorts_gv1, anello1.heatPorts_gv)
    annotation (Line(points={{220,20},{175,20}}, color={191,0,0}, thickness=0.5));
  connect(heatPorts_gv2, anello2.heatPorts_gv)
    annotation (Line(points={{-220,20},{-175,20}}, color={191,0,0}, thickness=0.5));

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
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-220,-200},{220,220}}), graphics={Rectangle(extent={{-58,80},{82,-168}}, lineColor={255,240,230}, fillColor={255,240,230}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{-54,78},{-24,67}}, textColor={70,70,70}, textString="Vessel", textStyle={TextStyle.Bold})}),
    Documentation(info="<html>
<p>Two-loop primary of SeaCoreTP (phase F7, TP-D-24): layout, positions, data, interface and result names of
<code>SeaCore.Primary.LoopPrimary</code>. The components are chosen by their role in the circuit (TP-D-15):</p>
<ul>
<li>vessel, where the net flow never reverses: ThermoPower <code>Header</code> (inlet annulus, lower and upper plenum) and
<code>Flow1DFV</code> (downcomer), both with the static head of the effective gravity in series; TANDEM core (F2);
ThermoPower spray valve;</li>
<li>loops, where the flow reverses when one pump stops: <code>SeaCore.Primary.Components.Loop</code> (pipes, U-tubes, pump and
motor); surge line and two-region pressurizer of SeaCore.</li>
</ul>
</html>"));
end LoopPrimary;
