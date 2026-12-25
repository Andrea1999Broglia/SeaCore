within SeaCoreTP.Secondary;
model FeedwaterSystem
  "Condensate and feedwater on ThermoPower and SeaCore components: extraction pump, deaerator, feed pump, feedwater heater, valves (interface and data of SeaCore.Secondary.Components.FeedwaterSystem)"
  import Modelica.Units.SI;
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Medium";
  outer ThermoPower.System system
    annotation (Placement(transformation(extent={{-209,171},{-191,189}})));
  parameter SeaCore.Secondary.Data.Secondary ds = SeaCore.Secondary.Data.Secondary() "Cycle data";
  parameter Real k_livello(unit="1/m") = 2 "Proportional gain of the deaerator level on the condensate valve";
  parameter Real apertura0_condensa(unit="1") = 0.47 "Opening of the condensate valve at nominal level (about 30 kg/s)";
  parameter Real k_portata(unit="1") = 1 "Gain of the flow PI (opening per relative flow error)";
  parameter SI.Time Ti_portata = 5 "Integral time of the flow PI";

  Modelica.Fluid.Interfaces.FluidPort_a port_condensa(redeclare package Medium = Medium) "From the hotwell"
    annotation (Placement(transformation(extent={{170,190},{190,210}}), iconTransformation(extent={{50,90},{70,110}})));
  Modelica.Fluid.Interfaces.FluidPorts_a ports_drenaggi[1](redeclare each package Medium = Medium)
    "Drains to the deaerator (moisture separator)"
    annotation (Placement(transformation(extent={{-5,-20},{5,20}}, rotation=90, origin={-20,200}), iconTransformation(extent={{-5,-20},{5,20}}, rotation=90, origin={-60,100})));
  Modelica.Fluid.Interfaces.FluidPort_a port_spillamento_dea(redeclare package Medium = Medium) "Steam to the deaerator"
    annotation (Placement(transformation(extent={{12.4,190},{32.4,210}}), iconTransformation(extent={{10,90},{30,110}})));
  Modelica.Fluid.Interfaces.FluidPort_a port_spillamento_pre(redeclare package Medium = Medium) "Steam to the feedwater heater"
    annotation (Placement(transformation(extent={{-116.2,190},{-96.2,210}}), iconTransformation(extent={{-30,90},{-10,110}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_alimento(redeclare package Medium = Medium) "Feedwater to the SGs"
    annotation (Placement(transformation(extent={{-230,-70},{-210,-50}}), iconTransformation(extent={{-110,-10},{-90,10}})));
  Modelica.Blocks.Interfaces.RealInput portata_richiesta(unit="kg/s") "Requested feedwater flow"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=180, origin={230,-180}), iconTransformation(extent={{-10,-10},{10,10}}, rotation=180, origin={110,0})));

  // Condensate: SeaCore pump (TP-D-17), ThermoPower valve, SeaCore deaerator (TP-D-18)
  SeaCore.ThermalHydraulics.Pump pompaCondensa(redeclare package Medium = Medium, m_flow_nom=ds.m_BP2,
    dp_nom=ds.dp_pompa_condensa, w_nom=188.5, J=5, d_nom=992, m_flow_start=ds.m_BP2)
    annotation (Placement(transformation(extent={{156,64},{124,96}})));
  SeaCore.Primary.Components.SimpleInductionMotor motoreCondensa(w_nom=188.5, tau_nom=pompaCondensa.tau_nom)
    annotation (Placement(transformation(extent={{-13,-13},{13,13}}, rotation=-90, origin={140,125})));
  ThermoPower.Water.ValveLiq valvolaCondensa(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=ds.Kv_condensa, pnom=ds.p_spillamento + 2e5, dpnom=2e5, wnom=ds.m_BP2, rhonom=992) "Condensate valve"
    annotation (Placement(transformation(extent={{100,70},{80,90}})));
  SeaCore.Secondary.Components.TwoPhaseTank degasatore(redeclare package Medium = Medium, nPorts=5,
    V=ds.V_degasatore, A=ds.A_degasatore, p_start=ds.p_spillamento, livello_start=ds.livello_degasatore)
    "Deaerator: SeaCore TwoPhaseTank (TP-D-18)"
    annotation (Placement(transformation(extent={{2,-16},{70,36}})));
  // Feedwater: SeaCore pump, heater tubes and heater shell, ThermoPower valves
  SeaCore.ThermalHydraulics.Pump pompaAlimento(redeclare package Medium = Medium, m_flow_nom=ds.m_vapore,
    dp_nom=ds.dp_pompa_alimento, w_nom=377, J=10, d_nom=943, m_flow_start=ds.m_vapore)
    annotation (Placement(transformation(extent={{11,-44},{-21,-76}})));
  SeaCore.Primary.Components.SimpleInductionMotor motoreAlimento(w_nom=377, tau_nom=pompaAlimento.tau_nom)
    annotation (Placement(transformation(extent={{-13,-13},{13,13}}, rotation=90, origin={-5,-108})));
  SeaCore.ThermalHydraulics.Pipe tubiPreriscaldatore(redeclare package Medium = Medium, nNodi=5,
    r_a={0, 0, 0}, r_b={ds.L_tubi_preriscaldatore, 0, 0}, A=ds.A_tubi_preriscaldatore,
    D_h=ds.D_tubi_preriscaldatore, scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.Costante,
    alpha_nom=ds.alpha_preriscaldatore, dp_nom=1e5, m_flow_nom=ds.m_vapore, m_flow_small=0.01*ds.m_vapore,
    p_a_start=6.2e6, T_start=403.15, m_flow_start=ds.m_vapore)
    "Feedwater side of the heater: SeaCore Pipe with the SeaCore data (TP-D-13: after a scram the flow goes to zero and the ThermoPower Flow1DFV stops on reverse flow, L-TP-02)"
    annotation (Placement(transformation(extent={{-69,-74},{-121,-46}})));
  SeaCore.Secondary.Components.TwoPhaseTank mantello(redeclare package Medium = Medium, nPorts=1,
    V=ds.V_preriscaldatore, A=ds.A_preriscaldatore, scaricatore=true, livello_scaricatore=0.4, k_scaricatore=20,
    p_start=ds.p_separatore - 2e4, livello_start=0.5)
    "Heater shell: SeaCore TwoPhaseTank (TP-D-18; initial level = 0.4 m + about 2 kg/s of condensate / 20)"
    annotation (Placement(transformation(extent={{-123,10},{-67,50}})));
  ThermoPower.Water.ValveLiq ricircolo(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=0.94, pnom=6.4e6, dpnom=6.3e6, wnom=2, rhonom=943, useThetaInput=false)
    "Minimum-flow recirculation line of the feed pump (about 2 kg/s to the deaerator)"
    annotation (Placement(transformation(extent={{-39,-37},{-21,-19}})));
  ThermoPower.Water.ValveLiq valvolaAlimento(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=ds.Kv_alimento, pnom=ds.p_vapore + 5e5, dpnom=5e5, wnom=ds.m_vapore, rhonom=943) "Feedwater valve"
    annotation (Placement(transformation(extent={{-155,-50},{-175,-70}})));

  // Local controls, as SeaCore
  Modelica.Blocks.Sources.RealExpression aperturaCondensa(y=min(1, max(0.02, apertura0_condensa
    - k_livello*(degasatore.livello - ds.livello_degasatore)))) "More level in the deaerator: less condensate"
    annotation (Placement(transformation(extent={{-14,-9},{14,9}}, rotation=-90, origin={90,120})));
  Modelica.Blocks.Continuous.LimPID pidAlimento(controllerType=Modelica.Blocks.Types.SimpleController.PI,
    k=k_portata, Ti=Ti_portata, yMax=1, yMin=0, initType=Modelica.Blocks.Types.Init.SteadyState)
    "Feedwater flow = requested flow (PI, initialised at steady state)"
    annotation (Placement(transformation(extent={{-108,-137},{-132,-113}})));
  Modelica.Blocks.Math.Gain portataRichiestaRel(k=1/ds.m_vapore)
    annotation (Placement(transformation(extent={{-51,-134},{-69,-116}})));
  Modelica.Blocks.Sources.RealExpression portataMisurataRel(y=valvolaAlimento.w/ds.m_vapore)
    annotation (Placement(transformation(extent={{-66,-174},{-94,-156}})));
  Modelica.Blocks.Sources.BooleanConstant motoriAccesi(k=true)
    annotation (Placement(transformation(extent={{68,-143},{52,-127}})));

  SI.Power W_pompe = pompaCondensa.W_albero + pompaAlimento.W_albero "Pump power given to the fluid";
equation
  connect(port_condensa, pompaCondensa.port_a)
    annotation (Line(points={{180,200},{180,80},{156,80}}, color={0,127,255}, thickness=0.5));
  connect(pompaCondensa.port_b, valvolaCondensa.inlet)
    annotation (Line(points={{124,80},{100,80}}, color={0,127,255}, thickness=0.5));
  connect(valvolaCondensa.outlet, degasatore.ports[1])
    annotation (Line(points={{80,80},{22.4,80},{22.4,33.4}}, color={0,127,255}, thickness=0.5));
  connect(port_spillamento_dea, degasatore.ports[2])
    annotation (Line(points={{22.4,200},{22.4,33.4}}, color={0,127,255}, thickness=0.5));
  connect(ports_drenaggi[1], degasatore.ports[3])
    annotation (Line(points={{-20,200},{-20,100},{22.4,100},{22.4,33.4}}, color={0,127,255}, thickness=0.5));
  connect(mantello.port_liquido, degasatore.ports[4])
    annotation (Line(points={{-95,12},{-95,-8},{-30,-8},{-30,60},{22.4,60},{22.4,33.4}}, color={0,127,255}, thickness=0.5));
  connect(degasatore.port_liquido, pompaAlimento.port_a)
    annotation (Line(points={{36,-13.4},{36,-60},{11,-60}}, color={0,127,255}, thickness=0.5));
  connect(pompaAlimento.port_b, tubiPreriscaldatore.port_a)
    annotation (Line(points={{-21,-60},{-69,-60}}, color={0,127,255}, thickness=0.5));
  connect(pompaAlimento.port_b, ricircolo.inlet)
    annotation (Line(points={{-21,-60},{-50,-60},{-50,-28},{-39,-28}}, color={0,127,255}, thickness=0.5));
  connect(ricircolo.outlet, degasatore.ports[5])
    annotation (Line(points={{-21,-28},{-12,-28},{-12,60},{22.4,60},{22.4,33.4}}, color={0,127,255}, thickness=0.5));
  connect(tubiPreriscaldatore.port_b, valvolaAlimento.inlet)
    annotation (Line(points={{-121,-60},{-155,-60}}, color={0,127,255}, thickness=0.5));
  connect(valvolaAlimento.outlet, port_alimento)
    annotation (Line(points={{-175,-60},{-220,-60}}, color={0,127,255}, thickness=0.5));
  connect(port_spillamento_pre, mantello.ports[1])
    annotation (Line(points={{-106.2,200},{-106.2,48}}, color={0,127,255}, thickness=0.5));
  for i in 1:5 loop
    connect(tubiPreriscaldatore.heatPorts[i], mantello.heatPort)
      annotation (Line(points={{-95,-53},{-95,-30},{-145,-30},{-145,30},{-123,30}}, color={191,0,0}, thickness=0.5));
  end for;
  connect(motoreCondensa.flange, pompaCondensa.flange)
    annotation (Line(points={{140,112},{140,96}}, color={0,0,0}, thickness=0.5));
  connect(motoreAlimento.flange, pompaAlimento.flange)
    annotation (Line(points={{-5,-95},{-5,-76}}, color={0,0,0}, thickness=0.5));
  connect(motoriAccesi.y, motoreCondensa.acceso)
    annotation (Line(points={{51.2,-135},{51.2,-155},{200,-155},{200,150},{140,150},{140,139.3}}, color={255,0,255}, thickness=0.25));
  connect(motoriAccesi.y, motoreAlimento.acceso)
    annotation (Line(points={{51.2,-135},{-5,-135},{-5,-122.3}}, color={255,0,255}, thickness=0.25));
  connect(aperturaCondensa.y, valvolaCondensa.theta)
    annotation (Line(points={{90,104.6},{90,88}}, color={0,0,127}, thickness=0.25));
  connect(portata_richiesta, portataRichiestaRel.u)
    annotation (Line(points={{230,-180},{-35,-180},{-35,-125},{-49.2,-125}}, color={0,0,127}, thickness=0.25));
  connect(portataRichiestaRel.y, pidAlimento.u_s)
    annotation (Line(points={{-69.9,-125},{-105.6,-125}}, color={0,0,127}, thickness=0.25));
  connect(portataMisurataRel.y, pidAlimento.u_m)
    annotation (Line(points={{-95.4,-165},{-120,-165},{-120,-139.4}}, color={0,0,127}, thickness=0.25));
  connect(pidAlimento.y, valvolaAlimento.theta)
    annotation (Line(points={{-133.2,-125},{-165,-125},{-165,-68}}, color={0,0,127}, thickness=0.25));
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,0}, fillColor={250,250,250}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-45,65},{55,25}}, lineColor={0,0,0}, fillColor={170,213,255}, fillPattern=FillPattern.Solid, radius=15),
      Rectangle(extent={{-44,45},{54,26}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid, radius=12),
      Line(points={{60,100},{60,80},{80,80},{80,45},{55,45}}, color={0,127,255}, thickness=1),
      Line(points={{5,25},{5,-50},{-85,-50},{-85,0},{-100,0}}, color={0,127,255}, thickness=1),
      Ellipse(extent={{-11,-34},{21,-66}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Polygon(points={{-11,-50},{10,-38},{10,-62},{-11,-50}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-72,-28},{-28,-72}}, lineColor={0,0,0}, fillColor={255,225,210}, fillPattern=FillPattern.Solid),
      Line(points={{-66,-66},{-34,-62},{-34,-58},{-66,-54},{-66,-50},{-34,-46},{-34,-42},{-66,-38},{-66,-34}}, color={0,127,255}, thickness=0.75),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-220,-200},{220,200}}), graphics={Rectangle(extent={{-155,62},{-50,-85}}, lineColor={232,243,255}, fillColor={232,243,255}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{-151,60},{-71,49}}, textColor={70,70,70}, textString="Feedwater heater", textStyle={TextStyle.Bold})}),
    Documentation(info="<html>
<p>Phase F5 of SeaCoreTP: the feedwater system of <code>SeaCore.Secondary.Components.FeedwaterSystem</code> (same
interface, data, controls) with ThermoPower valves (<code>ValveLiq</code>, <code>Kv</code> from the SeaCore data). The
feedwater side of the heater is the SeaCore <code>Pipe</code> (TP-D-13): after a scram its flow goes to zero, and the
ThermoPower <code>Flow1DFV</code> used until 2026-12-15 stopped the ship on reverse flow (L-TP-02).
SeaCore pumps with the SeaCore motors (TP-D-17: they stop in the ship scenarios, L-TP-01) and SeaCore <code>TwoPhaseTank</code> as deaerator and heater shell (TP-D-18).</p>
</html>"));
end FeedwaterSystem;
