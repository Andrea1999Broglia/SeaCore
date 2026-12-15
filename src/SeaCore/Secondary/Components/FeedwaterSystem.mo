within SeaCore.Secondary.Components;
model FeedwaterSystem "Condensate and feedwater: extraction pump, deaerator, feed pump, feedwater heater, valves"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Medium" annotation (choicesAllMatching=true);

  parameter SeaCore.Secondary.Data.Secondary ds = SeaCore.Secondary.Data.Secondary() "Cycle data";
  parameter Real k_livello(unit="1/m") = 2 "Proportional gain of the deaerator level on the condensate valve";
  parameter Real apertura0_condensa(unit="1") = 0.47 "Opening of the condensate valve at nominal level (about 30 kg/s)";
  parameter Real k_portata(unit="1") = 1 "Gain of the flow PI (opening per relative flow error)";
  parameter Modelica.Units.SI.Time Ti_portata = 5 "Integral time of the flow PI";

  Modelica.Fluid.Interfaces.FluidPort_a port_condensa(redeclare package Medium = Medium) "From the hotwell"
    annotation (Placement(transformation(extent={{50,90},{70,110}})));
  Modelica.Fluid.Interfaces.FluidPorts_a ports_drenaggi[1](redeclare each package Medium = Medium)
    "Drains to the deaerator (moisture separator)"
    annotation (Placement(transformation(extent={{-5,-20},{5,20}}, rotation=90, origin={-60,100})));
  Modelica.Fluid.Interfaces.FluidPort_a port_spillamento_dea(redeclare package Medium = Medium) "Steam to the deaerator"
    annotation (Placement(transformation(extent={{10,90},{30,110}})));
  Modelica.Fluid.Interfaces.FluidPort_a port_spillamento_pre(redeclare package Medium = Medium) "Steam to the feedwater heater"
    annotation (Placement(transformation(extent={{-30,90},{-10,110}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_alimento(redeclare package Medium = Medium) "Feedwater to the SGs"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Blocks.Interfaces.RealInput portata_richiesta(unit="kg/s") "Requested feedwater flow"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=180, origin={110,0})));

  // Condensate
  SeaCore.ThermalHydraulics.Pump pompaCondensa(redeclare package Medium = Medium, m_flow_nom=ds.m_BP2,
    dp_nom=ds.dp_pompa_condensa, w_nom=188.5, J=5, d_nom=992, m_flow_start=ds.m_BP2);
  SeaCore.Primary.Components.SimpleInductionMotor motoreCondensa(w_nom=188.5, tau_nom=pompaCondensa.tau_nom);
  Modelica.Fluid.Valves.ValveIncompressible valvolaCondensa(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=ds.Kv_condensa, dp_nominal=2e5, m_flow_nominal=ds.m_BP2);
  SeaCore.Secondary.Components.TwoPhaseTank degasatore(redeclare package Medium = Medium, nPorts=5,
    V=ds.V_degasatore, A=ds.A_degasatore, p_start=ds.p_spillamento, livello_start=ds.livello_degasatore);
  // Feedwater
  SeaCore.ThermalHydraulics.Pump pompaAlimento(redeclare package Medium = Medium, m_flow_nom=ds.m_vapore,
    dp_nom=ds.dp_pompa_alimento, w_nom=377, J=10, d_nom=943, m_flow_start=ds.m_vapore);
  SeaCore.Primary.Components.SimpleInductionMotor motoreAlimento(w_nom=377, tau_nom=pompaAlimento.tau_nom);
  SeaCore.ThermalHydraulics.Pipe tubiPreriscaldatore(redeclare package Medium = Medium, nNodi=5,
    r_a={0, 0, 0}, r_b={ds.L_tubi_preriscaldatore, 0, 0}, A=ds.A_tubi_preriscaldatore,
    D_h=ds.D_tubi_preriscaldatore, scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.Costante,
    alpha_nom=ds.alpha_preriscaldatore, dp_nom=1e5, m_flow_nom=ds.m_vapore, m_flow_small=0.01*ds.m_vapore,
    p_a_start=6.2e6, T_start=403.15, m_flow_start=ds.m_vapore)
    "Feedwater side of the heater. m_flow_small = 0.01 m_nom: with 0.1 m_nom (4.2 kg/s), after the turbine trip
     the feedwater flow (about 1.5 kg/s) fell into the regularised zone, where the enthalpy transport
     partly uses the downstream enthalpy: the tubes cooled below 25 °C and the feedwater reached the SG at about 12 °C";
  SeaCore.Secondary.Components.TwoPhaseTank mantello(redeclare package Medium = Medium, nPorts=1,
    V=ds.V_preriscaldatore, A=ds.A_preriscaldatore, scaricatore=true, livello_scaricatore=0.4, k_scaricatore=20,
    p_start=ds.p_separatore - 2e4, livello_start=0.5)
    "Heater shell (initial level = 0.4 m + about 2 kg/s of condensate / 20)";
  Modelica.Fluid.Valves.ValveIncompressible ricircolo(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=0.94, dp_nominal=6.3e6, m_flow_nominal=2)
    "Minimum-flow recirculation line of the feed pump (about 2 kg/s to the deaerator)";
  Modelica.Fluid.Valves.ValveIncompressible valvolaAlimento(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=ds.Kv_alimento, dp_nominal=5e5, m_flow_nominal=ds.m_vapore);

  // Local controls (proportional with bias; the fine control is in Controlli)
  Modelica.Blocks.Sources.RealExpression aperturaCondensa(y=min(1, max(0.02, apertura0_condensa
    - k_livello*(degasatore.livello - ds.livello_degasatore)))) "More level in the deaerator: less condensate";
  Modelica.Blocks.Continuous.LimPID pidAlimento(controllerType=Modelica.Blocks.Types.SimpleController.PI,
    k=k_portata, Ti=Ti_portata, yMax=1, yMin=0, initType=Modelica.Blocks.Types.Init.SteadyState)
    "Feedwater flow = requested flow (PI, initialised at steady state)";
  Modelica.Blocks.Math.Gain portataRichiestaRel(k=1/ds.m_vapore);
  Modelica.Blocks.Sources.RealExpression portataMisurataRel(y=valvolaAlimento.m_flow/ds.m_vapore);
  Modelica.Blocks.Sources.BooleanConstant motoriAccesi(k=true);

  SI.Power W_pompe = pompaCondensa.W_albero + pompaAlimento.W_albero "Pump power given to the fluid";

equation
  connect(port_condensa, pompaCondensa.port_a);
  connect(pompaCondensa.port_b, valvolaCondensa.port_a);
  connect(valvolaCondensa.port_b, degasatore.ports[1]);
  connect(port_spillamento_dea, degasatore.ports[2]);
  connect(ports_drenaggi[1], degasatore.ports[3]);
  connect(mantello.port_liquido, degasatore.ports[4]);
  connect(degasatore.port_liquido, pompaAlimento.port_a);
  connect(pompaAlimento.port_b, tubiPreriscaldatore.port_a);
  connect(pompaAlimento.port_b, ricircolo.port_a);
  connect(ricircolo.port_b, degasatore.ports[5]);
  ricircolo.opening = 1;
  connect(tubiPreriscaldatore.port_b, valvolaAlimento.port_a);
  connect(valvolaAlimento.port_b, port_alimento);
  connect(port_spillamento_pre, mantello.ports[1]);
  for i in 1:5 loop
    connect(tubiPreriscaldatore.heatPorts[i], mantello.heatPort);
  end for;
  connect(motoreCondensa.flange, pompaCondensa.flange);
  connect(motoreAlimento.flange, pompaAlimento.flange);
  connect(motoriAccesi.y, motoreCondensa.acceso);
  connect(motoriAccesi.y, motoreAlimento.acceso);
  connect(aperturaCondensa.y, valvolaCondensa.opening);
  connect(portata_richiesta, portataRichiestaRel.u);
  connect(portataRichiestaRel.y, pidAlimento.u_s);
  connect(portataMisurataRel.y, pidAlimento.u_m);
  connect(pidAlimento.y, valvolaAlimento.opening);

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
    Documentation(info="<html>
<p>Hotwell → extraction pump → condensate valve (deaerator level) → deaerator (it also receives the
LP extraction, the separator drain and the heater drain) → feed pump → heater tubes
(shell heated by the steam at the HP exhaust) → feedwater valve (requested flow) → SG.</p>
<p>The minimum-flow recirculation line (about 2 kg/s) protects the feed pump with the valve closed. The heater tubes
are regularised with m_flow_small = 0.01 m_flow_nom (see the description of <code>tubiPreriscaldatore</code>).
The pump motors are simplified induction motors always on; the ship grid does not model their electrical dynamics.</p>
</html>"));
end FeedwaterSystem;
