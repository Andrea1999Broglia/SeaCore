within SeaCore.Primary.Components;
model Loop "Primary loop: hot leg (with junction for the surge line), SG U-tubes, pump, cold leg"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Coolant medium" annotation (choicesAllMatching=true);

  parameter SeaCore.Primary.Data.LoopPrimary dp = SeaCore.Primary.Data.LoopPrimary() "Primary data";
  parameter Real lato(unit="1") = 1 "+1: loop 1 (port side, y > 0); -1: loop 2 (mirrored)";
  parameter Boolean pompaRegime = true "true: pump speed at steady state at the start; false: w = w_start"
    annotation (Evaluate=true);
  parameter SI.AngularVelocity w_pompa_start = dp.w_pompa "Initial pump speed (if not at steady state)";
  parameter SI.MassFlowRate m_flow_start = dp.m_flow_anello "Initial flow (guess value)";
  parameter SeaCore.ThermalHydraulics.Types.HeatTransferModel scambioGV=
    SeaCore.ThermalHydraulics.Types.HeatTransferModel.Ideale
    "Heat transfer in the SG tubes: Ideale with GVIdeale (global UA), DittusBoelter with GeneratoreVapore (explicit wall)"
    annotation (Evaluate=true);
  parameter Real m_flow_small_rel(unit="1") = 0.01
    "Regularisation of the pipes around zero flow, relative to the nominal one (flow reversal)";

  final parameter Integer nGV = dp.nNodi_gv "Nodes per leg of the U-tubes";
  final parameter Real[3] sp = {1, lato, 1} "Mirror y -> lato*y";

  Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium) "From the outlet nozzle of the vessel"
    annotation (Placement(transformation(extent={{-110,50},{-90,70}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium) "To the inlet nozzle of the vessel"
    annotation (Placement(transformation(extent={{-110,-70},{-90,-50}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_surge(redeclare package Medium = Medium)
    "Surge line branch on the hot leg (closed if left unconnected)"
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_gv[2*nGV]
    "Walls of the SG tubes: first the upward leg (from the bottom), then the downward leg (from the top)"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));
  Modelica.Blocks.Interfaces.BooleanInput pompa_accesa "Power supply of the pump motor"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=90, origin={-20,-110})));

  SeaCore.ThermalHydraulics.Pipe gambaCalda1(redeclare package Medium = Medium,
    r_a=sp .* {0, dp.y_ugelli, dp.z_ugelli}, r_b=sp .* dp.r_giunzione, A=dp.A_gamba,
    dp_nom=dp.dp_gamba_calda/3, m_flow_nom=dp.m_flow_anello, m_flow_small=m_flow_small_rel*dp.m_flow_anello,
    p_a_start=dp.p_nom + 0.04e6, T_start=dp.T_calda, m_flow_start=m_flow_start) "Nozzle - junction";
  SeaCore.ThermalHydraulics.Volume giunzione(redeclare package Medium = Medium, nPorts=3, V=dp.V_giunzione,
    m_flow_small=0.1*dp.m_flow_surge,
    r=sp .* dp.r_giunzione, p_start=dp.p_nom + 0.03e6, T_start=dp.T_calda) "Surge line branch";
  SeaCore.ThermalHydraulics.Pipe gambaCalda2(redeclare package Medium = Medium,
    r_a=sp .* dp.r_giunzione, r_b=sp .* {0, dp.y_gv, dp.z_piastra_gv}, A=dp.A_gamba,
    dp_nom=2*dp.dp_gamba_calda/3, m_flow_nom=dp.m_flow_anello, m_flow_small=m_flow_small_rel*dp.m_flow_anello,
    p_a_start=dp.p_nom + 0.03e6, T_start=dp.T_calda, m_flow_start=m_flow_start) "Junction - SG inlet head";
  SeaCore.ThermalHydraulics.Pipe gvSalita(redeclare package Medium = Medium, nNodi=nGV,
    r_a=sp .* {0, dp.y_gv, dp.z_piastra_gv}, r_b=sp .* {0, dp.y_gv, dp.z_curva_gv}, L=dp.L_ramo_gv,
    A=dp.A_gv, D_h=dp.D_h_gv, scambio=scambioGV, n_Pr=0.3, dp_nom=dp.dp_gv/2, m_flow_nom=dp.m_flow_anello,
    m_flow_small=m_flow_small_rel*dp.m_flow_anello, p_a_start=dp.p_nom, T_start=(dp.T_calda*3 + dp.T_fredda)/4, m_flow_start=m_flow_start) "U-tubes, upward leg";
  SeaCore.ThermalHydraulics.Pipe gvDiscesa(redeclare package Medium = Medium, nNodi=nGV,
    r_a=sp .* {0, dp.y_gv, dp.z_curva_gv}, r_b=sp .* {0, dp.y_gv, dp.z_piastra_gv}, L=dp.L_ramo_gv,
    A=dp.A_gv, D_h=dp.D_h_gv, scambio=scambioGV, n_Pr=0.3, dp_nom=dp.dp_gv/2, m_flow_nom=dp.m_flow_anello,
    m_flow_small=m_flow_small_rel*dp.m_flow_anello, p_a_start=dp.p_nom - 0.1e6, T_start=(dp.T_calda + dp.T_fredda*3)/4, m_flow_start=m_flow_start) "U-tubes, downward leg";
  SeaCore.ThermalHydraulics.Pipe gambaFredda1(redeclare package Medium = Medium,
    r_a=sp .* {0, dp.y_gv, dp.z_piastra_gv}, r_b=sp .* dp.r_pompa, A=dp.A_gamba,
    dp_nom=dp.dp_gamba_fredda, m_flow_nom=dp.m_flow_anello, m_flow_small=m_flow_small_rel*dp.m_flow_anello,
    p_a_start=dp.p_nom - 0.18e6, T_start=dp.T_fredda, m_flow_start=m_flow_start) "SG outlet head - pump suction";
  SeaCore.ThermalHydraulics.Pump pompa(redeclare package Medium = Medium,
    m_flow_nom=dp.m_flow_anello, dp_nom=dp.dp_pompa, w_nom=dp.w_pompa, J=dp.J_pompa, eta_nom=dp.eta_pompa,
    d_nom=Medium.density_pTX(dp.p_nom, dp.T_fredda, Medium.X_default), m_flow_start=m_flow_start,
    inizializzazione=if pompaRegime then SeaCore.ThermalHydraulics.Types.Initialization.Regime
      else SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart, w_start=w_pompa_start);
  SeaCore.Primary.Components.SimpleInductionMotor motore(w_nom=dp.w_pompa, tau_nom=pompa.tau_nom,
    s_nom=dp.s_motore);
  SeaCore.ThermalHydraulics.Pipe gambaFredda2(redeclare package Medium = Medium,
    r_a=sp .* dp.r_pompa, r_b=sp .* {0, dp.y_ugelli, dp.z_ugelli}, A=dp.A_gamba,
    dp_nom=dp.dp_gamba_fredda, m_flow_nom=dp.m_flow_anello, m_flow_small=m_flow_small_rel*dp.m_flow_anello,
    p_a_start=dp.p_nom + 0.2e6, T_start=dp.T_fredda, m_flow_start=m_flow_start) "Pump discharge - inlet nozzle";

  SI.MassFlowRate m_flow = gambaCalda1.m_flow[1] "Loop flow (positive in the normal direction)";
  SI.HeatFlowRate Q_gv = -(gvSalita.Q_tot + gvDiscesa.Q_tot) "Power given to the SG";
  SI.Temperature T_calda = gambaCalda2.medium[1].T "Hot-leg temperature";
  SI.Temperature T_fredda = gambaFredda2.medium[1].T "Cold-leg temperature";

equation
  connect(port_a, gambaCalda1.port_a);
  connect(gambaCalda1.port_b, giunzione.ports[1]);
  connect(giunzione.ports[2], gambaCalda2.port_a);
  connect(giunzione.ports[3], port_surge);
  connect(gambaCalda2.port_b, gvSalita.port_a);
  connect(gvSalita.port_b, gvDiscesa.port_a);
  connect(gvDiscesa.port_b, gambaFredda1.port_a);
  connect(gambaFredda1.port_b, pompa.port_a);
  connect(pompa.port_b, gambaFredda2.port_a);
  connect(gambaFredda2.port_b, port_b);
  connect(motore.flange, pompa.flange);
  connect(pompa_accesa, motore.acceso);
  for i in 1:nGV loop
    connect(heatPorts_gv[i], gvSalita.heatPorts[i]);
    connect(heatPorts_gv[nGV + i], gvDiscesa.heatPorts[i]);
  end for;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{0,60},{0,100}}, color={0,127,255}, thickness=1),
      Line(points={{-100,60},{60,60},{60,-60},{-100,-60}}, color={0,127,255}, thickness=3),
      Rectangle(extent={{35,45},{85,-35}}, lineColor={0,0,0}, fillColor={225,238,255}, fillPattern=FillPattern.Solid, radius=20),
      Line(points={{50,-30},{50,25},{70,25},{70,-30}}, color={191,0,0}, thickness=1),
      Ellipse(extent={{-45,-38},{1,-82}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Polygon(points={{-45,-60},{-12,-44},{-12,-76},{-45,-60}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Path: outlet nozzle of the vessel → hot leg (with the surge line junction) → SG U-tubes
(upward and downward leg, <code>heatPorts_gv</code> towards the secondary side) → cold leg → pump
(with simplified induction motor) → inlet nozzle of the vessel. Geometry and losses from
<code>Dati.Primario</code>; loop 2 is the mirror of loop 1 (<code>lato = -1</code>).</p>
</html>"));
end Loop;
