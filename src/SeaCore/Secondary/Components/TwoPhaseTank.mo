within SeaCore.Secondary.Components;
model TwoPhaseTank "Tank in liquid-vapour equilibrium: mixed inlets, liquid outlet at the bottom and vapour outlet at the top"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Two-phase medium" annotation (choicesAllMatching=true);

  parameter Integer nPorts = 0 "Number of inlet ports (mixture)" annotation (Dialog(connectorSizing=true));
  parameter Integer nVapore = 0 "Number of vapour outlets (top)" annotation (Dialog(connectorSizing=true));
  parameter SI.Volume V "Internal volume";
  parameter SI.Area A "Horizontal cross section (for the level)";
  parameter Boolean scaricatore = false
    "true: the liquid leaves through a steam trap (flow proportional to the excess level, free downstream pressure)"
    annotation (Evaluate=true);
  parameter SI.Length livello_scaricatore = 0.5 "Level held by the trap" annotation (Dialog(enable=scaricatore));
  parameter Real k_scaricatore(unit="kg/(s.m)") = 50 "Trap flow per metre of excess level"
    annotation (Dialog(enable=scaricatore));
  parameter SI.MassFlowRate m_flow_small = 1e-2 "Regularisation of the inflowing enthalpy at zero flow";

  // Initialization
  parameter Boolean regimeIniziale = true "true: der(p) = 0 and level = livello_start; false: start p and level"
    annotation (Evaluate=true);
  parameter Medium.AbsolutePressure p_start "Initial pressure" annotation (Dialog(tab="Initialization"));
  parameter SI.Length livello_start = 0.5 "Initial level (if not at steady state, or at steady state with a trap)"
    annotation (Dialog(tab="Initialization"));

  Modelica.Fluid.Interfaces.FluidPorts_b ports[nPorts](redeclare each package Medium = Medium)
    "Inlets (in outflow they give the mixture)"
    annotation (Placement(transformation(extent={{-10,-40},{10,40}}, rotation=90, origin={-40,90})));
  Modelica.Fluid.Interfaces.FluidPort_b port_liquido(redeclare package Medium = Medium) "Liquid outlet (bottom)"
    annotation (Placement(transformation(extent={{-10,-100},{10,-80}})));
  Modelica.Fluid.Interfaces.FluidPorts_b ports_vapore[nVapore](redeclare each package Medium = Medium)
    "Vapour outlets (top)"
    annotation (Placement(transformation(extent={{-10,-40},{10,40}}, rotation=90, origin={50,90})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPort "Heat exchange (at the saturation temperature)"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));

  final parameter Real phi_start(unit="1") = A*livello_start/V "Initial liquid volume fraction";
  final parameter Real x_start(unit="1") = (1 - phi_start)*Medium.dewDensity(Medium.setSat_p(p_start))
    /(phi_start*Medium.bubbleDensity(Medium.setSat_p(p_start)) + (1 - phi_start)*Medium.dewDensity(Medium.setSat_p(p_start)))
    "Initial quality consistent with livello_start";
  Medium.BaseProperties medium(preferredMediumStates=true, p(start=p_start),
    h(start=(1 - x_start)*Medium.bubbleEnthalpy(Medium.setSat_p(p_start)) + x_start*Medium.dewEnthalpy(Medium.setSat_p(p_start))))
    "Mixture in equilibrium";
  Medium.SaturationProperties sat = Medium.setSat_p(medium.p);
  SI.SpecificEnthalpy h_l = Medium.bubbleEnthalpy(sat);
  SI.SpecificEnthalpy h_v = Medium.dewEnthalpy(sat);
  Real x(unit="1") = noEvent(min(1, max(0, (medium.h - h_l)/(h_v - h_l)))) "Quality of the mixture";
  SI.Volume V_l = M*(1 - x)/Medium.bubbleDensity(sat) "Liquid volume";
  SI.Length livello = V_l/A "Liquid level";
  SI.Mass M "Mass";
  SI.Energy U "Internal energy";
  SI.MassFlowRate mb_flow "Net inflow";
  SI.EnthalpyFlowRate Hb_flow "Net inflowing enthalpy flow";

initial equation
  // Without a trap, at steady state the liquid mass is not set by the balances (any level is stationary):
  // the level is imposed.
  // With the trap choose livello_start = livello_scaricatore + expected flow/k_scaricatore
  if regimeIniziale then
    der(medium.p) = 0;
    livello = livello_start;
  else
    medium.p = p_start;
    livello = livello_start;
  end if;

equation
  medium.Xi = Medium.X_default[1:Medium.nXi];
  M = V*medium.d;
  U = M*medium.u;
  mb_flow = sum(ports.m_flow) + port_liquido.m_flow + sum(ports_vapore.m_flow);
  Hb_flow = sum(ports[i].m_flow*Modelica.Fluid.Utilities.regStep(ports[i].m_flow, inStream(ports[i].h_outflow),
    medium.h, m_flow_small) for i in 1:nPorts)
    + port_liquido.m_flow*Modelica.Fluid.Utilities.regStep(port_liquido.m_flow, inStream(port_liquido.h_outflow),
      port_liquido.h_outflow, m_flow_small)
    + sum(ports_vapore[i].m_flow*Modelica.Fluid.Utilities.regStep(ports_vapore[i].m_flow,
      inStream(ports_vapore[i].h_outflow), ports_vapore[i].h_outflow, m_flow_small) for i in 1:nVapore);
  der(M) = mb_flow;
  der(U) = Hb_flow + heatPort.Q_flow;
  heatPort.T = medium.T;

  for i in 1:nPorts loop
    ports[i].p = medium.p;
    ports[i].h_outflow = medium.h;
    ports[i].Xi_outflow = medium.Xi;
    ports[i].C_outflow = fill(0, Medium.nC);
  end for;

  // Liquid from the bottom (saturated liquid if the mixture is two-phase), vapour from the top
  port_liquido.h_outflow = noEvent(min(medium.h, h_l));

  if scaricatore then
    port_liquido.m_flow = -k_scaricatore*noEvent(max(0, livello - livello_scaricatore));
  else
    port_liquido.p = medium.p;
  end if;
  for i in 1:nVapore loop
    ports_vapore[i].p = medium.p;
    ports_vapore[i].h_outflow = noEvent(max(medium.h, h_v));
    ports_vapore[i].Xi_outflow = medium.Xi;
    ports_vapore[i].C_outflow = fill(0, Medium.nC);
  end for;
  port_liquido.Xi_outflow = medium.Xi;
  port_liquido.C_outflow = fill(0, Medium.nC);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-90,80},{90,-80}}, lineColor={0,0,0}, fillColor={170,213,255}, fillPattern=FillPattern.Solid, radius=40),
      Rectangle(extent={{-89,-5},{89,-45}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-89,-5},{89,-79}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid, radius=38),
      Rectangle(extent={{-90,80},{90,-80}}, lineColor={0,0,0}, radius=40),
      Text(extent={{-150,-120},{150,-160}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-28}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-90,80},{90,-80}}, lineColor={0,0,0}, fillColor={170,213,255}, fillPattern=FillPattern.Solid, radius=40),
      Rectangle(extent={{-89,-5},{89,-45}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-89,-5},{89,-79}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid, radius=38),
      Rectangle(extent={{-90,80},{90,-80}}, lineColor={0,0,0}, radius=40),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Liquid and vapour in equilibrium", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="dM/dt = Σ m,   dU/dt = Σ m h + Q", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="level = M (1 - x)/(ρ_l A)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="outlets: liquid min(h, h_l), vapour max(h, h_v)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="optional steam trap: m = k (level - level_trap)+", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Perfectly mixed volume in thermodynamic equilibrium (states p and h of the mixture), with mass and energy
balances. The liquid leaves from the bottom at saturation (h_l, or h if subcooled) and the vapour from the top (h_v, or h if
superheated); the inlets give the mixture in case of reverse flow. Level = liquid volume / cross section.</p>
<p>With <code>scaricatore=true</code> the liquid leaves through an ideal steam trap: flow proportional
to the excess level and independent downstream pressure (the pressure of the port is that of the downstream circuit).
Used for moisture separators and feedwater-heater shells, which drain to lower pressures.</p>
<p>Use: condenser (with the sea-water cooling on the heat port), deaerator, moisture separator,
feedwater-heater shell. No hydrostatic head (low tanks, at fixed elevation).</p>
</html>"));
end TwoPhaseTank;
