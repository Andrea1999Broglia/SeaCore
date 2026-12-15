within SeaCore.SteamGenerator.Interfaces;
partial model OnceThroughModule
  "Common interface of the once-through SG modules (finite volume and quasi-static): ports, positions and summary quantities"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Secondary medium" annotation (choicesAllMatching=true);

  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator d =
    SeaCore.SteamGenerator.Data.HelicalSteamGenerator() "SG data";
  parameter Integer n = 20 "Wall nodes (equal to the nodes of the primary side)";
  parameter SI.Position r_ingresso[3] = {0, 0, 0} "Feedwater inlet (bottom of the bundle) in the ship frame";
  parameter SI.Position r_uscita[3] = r_ingresso + {0, 0, d.H} "Steam outlet (top of the bundle) in the ship frame";
  parameter Medium.AbsolutePressure p_start = d.p_vapore "Initial secondary pressure";
  parameter Medium.Temperature T_start = d.T_alimento "Initial secondary temperature (tubes full of liquid)";
  parameter SI.Temperature T_parete_start = 553.15 "Initial wall temperature";
  parameter SI.Temperature T_parete_start_nodi[n] = fill(T_parete_start, n) "Initial wall temperature per node";
  parameter Medium.SpecificEnthalpy h_start_tubi[n] = fill(Medium.specificEnthalpy_pTX(p_start, T_start, Medium.X_default), n)
    "Initial enthalpy profile along the tubes, n equally spaced points from the bottom (for example Dati.h_tubi_regime)";
  final parameter SI.Area A_parete = d.A_parete "Mean area of the tube wall";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_primario[n]
    "Face of the wall towards the primary; node i goes from the bottom upwards"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Fluid.Interfaces.FluidPort_a port_alimento(redeclare package Medium = Medium) "Feedwater (bottom)"
    annotation (Placement(transformation(extent={{-10,-110},{10,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_vapore(redeclare package Medium = Medium) "Steam (top)"
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));

  SI.HeatFlowRate Q_primario = sum(heatPorts_primario.Q_flow) "Power received from the primary";
  SI.HeatFlowRate Q_secondario "Power given by the wall to the fluid in the tubes";
  SI.AbsolutePressure p_vapore = port_vapore.p "Steam pressure";
  SI.Temperature T_vapore "Steam temperature at the outlet";
  SI.TemperatureDifference surriscaldamento "Superheat at the outlet (negative if the outlet is not superheated)";
  Real x_uscita(unit="1") "Equilibrium quality at the outlet";
  SI.Mass M_secondario "Mass of water and steam in the tubes";
  SI.Energy U_secondario "Internal energy of the fluid in the tubes";
  SI.MassFlowRate m_vapore_uscita "Flow leaving the top (positive towards the steam line)";
  SI.SpecificEnthalpy h_vapore_uscita "Enthalpy of the fluid at the outlet";
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-70,98},{70,-98}}, lineColor={0,0,0}, fillColor={255,225,210}, fillPattern=FillPattern.Solid, radius=40),
      Line(points={{-48,-74},{48,-67.25},{48,-60.5},{-48,-53.75},{-48,-47},{48,-40.25},{48,-33.5},{-48,-26.75},{-48,-20}}, color={0,127,255}, thickness=1),
      Line(points={{-48,-20},{48,-13.75},{48,-7.5},{-48,-1.25},{-48,5},{48,11.25},{48,17.5},{-48,23.75},{-48,30}}, color={128,128,255}, thickness=1),
      Line(points={{-48,30},{48,35.5},{48,41},{-48,46.5},{-48,52},{48,57.5},{48,63},{-48,68.5},{-48,74}}, color={191,0,0}, thickness=1),
      Line(points={{0,-98},{-48,-74}}, color={0,127,255}, thickness=1),
      Line(points={{-48,74},{0,98}}, color={191,0,0}, thickness=1),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Common interface of the once-through SG module (iPWR): the finite-volume model
<code>HelicalSteamGenerator</code> and the quasi-static model <code>HelicalSteamGeneratorQS</code>
extend it, so the ship and the benches choose the model with a <code>replaceable</code> without changing connections or
summary quantities (the moving-boundary model that also extended it was dropped, finding G-13).</p>
</html>"));
end OnceThroughModule;
