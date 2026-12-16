within SeaCore.ThermalHydraulics;
model Volume "Perfectly mixed volume (plenum, junction) with N ports and hydrostatic head from the ship motion"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialMedium "Medium (single component)"
    annotation (choicesAllMatching=true);

  outer SeaCore.Environment.ShipMotion nave;

  // Geometry
  parameter Integer nPorts = 0
    "Number of ports (no connectorSizing: an unconnected port is closed, which connectorSizing forbids in Dymola)";
  parameter SI.Volume V "Volume";
  parameter SI.Position r[3] = {0, 0, 0} "Position of the centre of the volume in the ship frame";
  parameter SI.Position r_porte[nPorts, 3] = fill(r, nPorts) "Position of the ports in the ship frame";
  parameter SI.MassFlowRate m_flow_small = 1e-3
    "Flow below which the inflowing enthalpy is blended with that of the volume (no events at zero flow)";

  // Initialization
  parameter SeaCore.ThermalHydraulics.Types.Initialization inizializzazione=
    SeaCore.ThermalHydraulics.Types.Initialization.Regime "Initialization mode"
    annotation (Evaluate=true);
  parameter Medium.AbsolutePressure p_start = 15.5e6 "Initial pressure at the centre" annotation (Dialog(tab="Initialization"));
  parameter Medium.Temperature T_start = 573.15 "Initial temperature" annotation (Dialog(tab="Initialization"));
  parameter Medium.SpecificEnthalpy h_start = Medium.specificEnthalpy_pTX(p_start, T_start, Medium.X_default)
    "Initial enthalpy" annotation (Dialog(tab="Initialization"));

  Modelica.Fluid.Interfaces.FluidPorts_b ports[nPorts](redeclare each package Medium = Medium)
    "Fluid ports (an unconnected port is closed)"
    annotation (Placement(transformation(extent={{-10,-40},{10,40}}, rotation=90, origin={0,-100})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPort "Heat exchange with the walls"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));

  Medium.BaseProperties medium(preferredMediumStates=true, p(start=p_start), h(start=h_start))
    "Fluid state (at the centre of the volume)";
  SI.Mass M "Mass";
  SI.Energy U "Internal energy";
  SI.MassFlowRate mb_flow "Net inflow";
  SI.EnthalpyFlowRate Hb_flow "Net inflowing enthalpy flow";
  SI.PressureDifference dp_porte[nPorts] "Hydrostatic head from the centre to the ports (p_port - p)";

initial equation
  if inizializzazione == SeaCore.ThermalHydraulics.Types.Initialization.Regime then
    der(medium.p) = 0;
    der(medium.h) = 0;
  elseif inizializzazione == SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione then
    der(medium.p) = 0;
    medium.h = h_start;
  else
    medium.p = p_start;
    medium.h = h_start;
  end if;

equation
  medium.Xi = Medium.X_default[1:Medium.nXi];
  M = V*medium.d;
  U = M*medium.u;
  mb_flow = sum(ports.m_flow);
  Hb_flow = sum(ports[i].m_flow*Modelica.Fluid.Utilities.regStep(ports[i].m_flow, inStream(ports[i].h_outflow),
    medium.h, m_flow_small) for i in 1:nPorts);
  der(M) = mb_flow;
  der(U) = Hb_flow + heatPort.Q_flow;
  heatPort.T = medium.T;

  for i in 1:nPorts loop
    // gEff is affine in r: evaluating it at the midpoint gives the exact integral from the centre to the port
    dp_porte[i] = medium.d*(SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, (r + r_porte[i, :])/2)*(r_porte[i, :] - r));
    ports[i].p = medium.p + dp_porte[i];
    ports[i].h_outflow = medium.h;
    ports[i].Xi_outflow = medium.Xi;
    ports[i].C_outflow = fill(0, Medium.nC);
  end for;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Ellipse(extent={{-90,90},{90,-90}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.Sphere),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-28}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Ellipse(extent={{-90,90},{90,-90}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.Sphere),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Perfectly mixed volume with N ports", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="dM/dt = Σ m_k", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="dU/dt = Σ m_k h_k + Q", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="p_k = p + ρ g_eff·(r_k - r)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="T_heatPort = T", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Perfectly mixed volume with dynamic mass and energy balances:</p>
<pre>  dM/dt = sum(m_i)        dU/dt = sum(m_i * actualStream(h_i)) + Q</pre>
<p>(actualStream blended with <code>regStep</code> for |m_i| &lt; <code>m_flow_small</code>, so that no events are
generated when a flow oscillates around zero.)</p>
<p>The state pressure is the one at the centre <code>r</code>; each port sees the hydrostatic head
<code>p_i = p + d * gEff((r + r_i)/2)·(r_i - r)</code>, with the effective gravity of
<code>outer Environment.ShipMotion nave</code> (same convention as <code>Pipe</code>).
An unconnected port is closed (zero flow).</p>
<p>Limits: single-component medium without trace substances (<code>C_outflow</code> zero); uniform density
in the volume (no stratification); kinetic and potential energy neglected.</p>
</html>"));
end Volume;
