within SeaCore.ThermalHydraulics;
model HeatExchanger "Two-fluid counter-flow (or parallel-flow) heat exchanger: two Tubo with convection and a ParetePiana"
  import Modelica.Units.SI;

  replaceable package Medium1 = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Medium of side 1" annotation (choicesAllMatching=true);
  replaceable package Medium2 = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Medium of side 2" annotation (choicesAllMatching=true);

  parameter Integer nNodi(min=1) = 10 "Nodes along the exchanger (the same on both sides and in the wall)";
  parameter Boolean controcorrente = true "true: side 2 runs along the wall in the opposite direction to side 1"
    annotation (Evaluate=true);
  parameter SeaCore.ThermalHydraulics.Types.HeatTransferModel scambio=
    SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter "Heat transfer model on both sides"
    annotation (Evaluate=true);

  // Side 1
  parameter SI.Position r_a1[3] = {0, 0, 0} "Port a of side 1" annotation (Dialog(group="Side 1"));
  parameter SI.Position r_b1[3] = {L, 0, 0} "Port b of side 1" annotation (Dialog(group="Side 1"));
  parameter SI.Length L "Length of the paths" annotation (Dialog(group="Geometry"));
  parameter SI.Area A1 "Flow area of side 1" annotation (Dialog(group="Side 1"));
  parameter SI.Length D_h1 "Hydraulic diameter of side 1" annotation (Dialog(group="Side 1"));
  parameter SI.PressureDifference dp_nom1 "Nominal pressure drop of side 1" annotation (Dialog(group="Side 1"));
  parameter SI.MassFlowRate m_flow_nom1 "Nominal flow of side 1" annotation (Dialog(group="Side 1"));
  parameter Medium1.AbsolutePressure p_start1 "Initial pressure of side 1" annotation (Dialog(tab="Initialization"));
  parameter Medium1.Temperature T_start1 "Initial temperature of side 1" annotation (Dialog(tab="Initialization"));
  // Side 2
  parameter SI.Position r_a2[3] = if controcorrente then r_b1 else r_a1 "Port a of side 2" annotation (Dialog(group="Side 2"));
  parameter SI.Position r_b2[3] = if controcorrente then r_a1 else r_b1 "Port b of side 2" annotation (Dialog(group="Side 2"));
  parameter SI.Area A2 "Flow area of side 2" annotation (Dialog(group="Side 2"));
  parameter SI.Length D_h2 "Hydraulic diameter of side 2" annotation (Dialog(group="Side 2"));
  parameter SI.PressureDifference dp_nom2 "Nominal pressure drop of side 2" annotation (Dialog(group="Side 2"));
  parameter SI.MassFlowRate m_flow_nom2 "Nominal flow of side 2" annotation (Dialog(group="Side 2"));
  parameter Medium2.AbsolutePressure p_start2 "Initial pressure of side 2" annotation (Dialog(tab="Initialization"));
  parameter Medium2.Temperature T_start2 "Initial temperature of side 2" annotation (Dialog(tab="Initialization"));
  // Wall
  parameter SI.Area A_parete = 4*A1/D_h1*L "Wall area (default: wetted perimeter of side 1 x L)"
    annotation (Dialog(group="Wall"));
  parameter SI.Length s_parete "Wall thickness" annotation (Dialog(group="Wall"));
  parameter SI.ThermalConductivity lambda_parete = 16 "Wall conductivity" annotation (Dialog(group="Wall"));

  Modelica.Fluid.Interfaces.FluidPort_a port_a1(redeclare package Medium = Medium1) "Inlet of side 1"
    annotation (Placement(transformation(extent={{-110,50},{-90,70}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b1(redeclare package Medium = Medium1) "Outlet of side 1"
    annotation (Placement(transformation(extent={{90,50},{110,70}})));
  Modelica.Fluid.Interfaces.FluidPort_a port_a2(redeclare package Medium = Medium2) "Inlet of side 2"
    annotation (Placement(transformation(extent={{90,-70},{110,-50}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b2(redeclare package Medium = Medium2) "Outlet of side 2"
    annotation (Placement(transformation(extent={{-110,-70},{-90,-50}})));

  SeaCore.ThermalHydraulics.Pipe lato1(redeclare package Medium = Medium1, nNodi=nNodi,
    r_a=r_a1, r_b=r_b1, L=L, A=A1, D_h=D_h1, scambio=scambio, dp_nom=dp_nom1, m_flow_nom=m_flow_nom1,
    p_a_start=p_start1, T_start=T_start1, m_flow_start=m_flow_nom1)
    annotation (Placement(transformation(extent={{-45,80},{45,40}})));
  SeaCore.ThermalHydraulics.Pipe lato2(redeclare package Medium = Medium2, nNodi=nNodi,
    r_a=r_a2, r_b=r_b2, L=L, A=A2, D_h=D_h2, scambio=scambio, dp_nom=dp_nom2, m_flow_nom=m_flow_nom2,
    p_a_start=p_start2, T_start=T_start2, m_flow_start=m_flow_nom2)
    annotation (Placement(transformation(extent={{45,-80},{-45,-40}})));
  SeaCore.ThermalHydraulics.PlaneWall parete(nNodi=nNodi, A=A_parete, s=s_parete, lambda=lambda_parete,
    T_start=(T_start1 + T_start2)/2)
    annotation (Placement(transformation(extent={{-45,-22},{45,22}})));

  SI.HeatFlowRate Q_12 = -lato1.Q_tot "Power transferred from side 1 to side 2";

equation
  connect(port_a1, lato1.port_a)
    annotation (Line(points={{-100,60},{-45,60}}, color={0,127,255}, thickness=0.5));
  connect(lato1.port_b, port_b1)
    annotation (Line(points={{45,60},{100,60}}, color={0,127,255}, thickness=0.5));
  connect(port_a2, lato2.port_a)
    annotation (Line(points={{100,-60},{45,-60}}, color={0,127,255}, thickness=0.5));
  connect(lato2.port_b, port_b2)
    annotation (Line(points={{-45,-60},{-100,-60}}, color={0,127,255}, thickness=0.5));
  for i in 1:nNodi loop
    connect(lato1.heatPorts[i], parete.heatPorts_a[i])
      annotation (Line(points={{0,50},{0,11}}, color={191,0,0}, thickness=0.5));
    connect(lato2.heatPorts[if controcorrente then nNodi + 1 - i else i], parete.heatPorts_b[i])
      annotation (Line(points={{0,-50},{0,-11}}, color={191,0,0}, thickness=0.5));
  end for;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-100,80},{100,40}}, lineColor={0,0,0}, fillColor={255,127,80}, fillPattern=FillPattern.HorizontalCylinder),
      Rectangle(extent={{-100,20},{100,-20}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.Backward),
      Rectangle(extent={{-100,-40},{100,-80}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.HorizontalCylinder),
      Line(points={{-50,60},{50,60}}, color={255,255,255}, thickness=1, arrow={Arrow.None,Arrow.Filled}),
      Line(points={{50,-60},{-50,-60}}, color={255,255,255}, thickness=1, arrow={Arrow.None,Arrow.Filled}),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}})),
    Documentation(info="<html>
<p>Two <code>Pipe</code> with <code>nNodi</code> volumes and convection (<code>scambio</code>, default Dittus-Boelter) and a
<code>PlaneWall</code> with heat capacity. In counter-flow node i of side 1 is coupled to node
nNodi+1-i of side 2. The effective gravity acts on both sides (<code>inner Environment.ShipMotion nave</code> is required).</p>
<p>Single phase on both sides only: boiling and condensation have dedicated models
(steam generator, condenser).</p>
</html>"));
end HeatExchanger;
