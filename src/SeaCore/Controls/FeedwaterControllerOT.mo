within SeaCore.Controls;
block FeedwaterControllerOT
  "Feedwater of a once-through SG (iPWR, no level): load demand feedforward plus PI on the steam pressure"
  import Modelica.Units.SI;
  parameter SI.AbsolutePressure p_rif = 5.5e6 "Reference steam pressure";
  parameter Real k(unit="kg/(s.Pa)") = 1e-5 "Gain: 1 kg/s of feedwater per 0.1 MPa of error";
  parameter SI.Time Ti = 60 "Integral time";
  parameter SI.MassFlowRate m_max = 60 "Maximum feedwater flow (150 % of nominal)";
  parameter SI.MassFlowRate m_progetto = m_max
    "Feedwater cap with the turbine in service: design flow of the module (beyond it, at constant mean temperature, the SG
    does not superheat; A-CTL-14). Default m_max: no cap";
  parameter SI.MassFlowRate dm_pid = 2 "Maximum PI correction (5 % of nominal): the PI only corrects the model errors";
  parameter SI.SpecificEnthalpy dh_nom = 2.27e6
    "Nominal feedwater-steam enthalpy rise (141.7 °C -> 296 °C at 5.5 MPa) for the cross-limit with the power";
  parameter Real margine(unit="1") = 0.15
    "Margin of the cross-limit: feedwater up to 115 % of the available power (with a narrow margin the limit
    acts in transient power dips and the reactor-feedwater system collapses)";
  parameter SI.MassFlowRate dm_limite = 8
    "Absolute offset of the cross-limit (20 % of the nominal flow): the feedwater can lead the power, and the
    reactor follows it by feedback when the primary cools down (without offset they lock each other)";
  parameter Boolean usaSeguiPotenza = false
    "true: input seguiPotenza (after the turbine trip the feedwater follows the reactor power)"
    annotation (Evaluate=true);
  parameter Real margine_potenza(unit="1") = 0.05
    "With seguiPotenza: feedwater = (1 + margine_potenza) P/dh_nom (the enthalpy rise at low flow is smaller than the
    nominal one: without margin the SG removes less than the reactor heat)";
  parameter Real k_T(unit="kg/(s.K)") = 0.5
    "With seguiPotenza: additional feedwater per kelvin of mean temperature above the reference (about 1.1 MW/K per module: the SG
    brings the primary back to the reference in about 90 s, as the recirculating U-tube SG; without this term the feedwater
    removes only the reactor power and the rod control shuts the reactor down instead of keeping it in hot standby)";
  parameter Boolean usaLimiteSurriscaldamento = false
    "true: input surriscaldamento; below surriscaldamento_min the feedwater is reduced by k_surriscaldamento per kelvin
    (OTSG practice: the feedwater cannot exceed the flow the SG can superheat, A-CTL-14)"
    annotation (Evaluate=true);
  parameter SI.TemperatureDifference surriscaldamento_min = 15
    "Threshold of the limit (that of the slow limiter on the mean temperature, A-CTL-09; the trip is at 5 K)";
  parameter Real k_surriscaldamento(unit="kg/(s.K)") = 0.8
    "Feedwater reduction per kelvin below the threshold (2 % of the nominal flow per kelvin: -20 % at 5 K)";
  Modelica.Blocks.Interfaces.RealInput surriscaldamento(unit="K") if usaLimiteSurriscaldamento
    "Superheat at the outlet of its own SG"
    annotation (Placement(transformation(extent={{-120,-26},{-100,-6}})));
  Modelica.Blocks.Interfaces.BooleanInput seguiPotenza if usaSeguiPotenza
    "Turbine tripped: the feedwater follows the reactor power (runback), without PI on the pressure"
    annotation (Placement(transformation(extent={{-120,-90},{-100,-70}})));
  Modelica.Blocks.Interfaces.RealInput errore_Tmedia(unit="K") if usaSeguiPotenza
    "Mean primary temperature minus the reference in use (runback: the SG brings the primary back to the reference)"
    annotation (Placement(transformation(extent={{-120,-58},{-100,-38}})));
  Modelica.Blocks.Interfaces.RealInput p_vapore(unit="Pa") "Steam pressure at the SG outlet"
    annotation (Placement(transformation(extent={{-120,70},{-100,90}})));
  Modelica.Blocks.Interfaces.RealInput portata_richiesta(unit="kg/s")
    "Steam flow requested by the turbine load (feedforward): not the measured flow, see the documentation"
    annotation (Placement(transformation(extent={{-120,38},{-100,58}})));
  Modelica.Blocks.Interfaces.RealInput potenza_disponibile(unit="W")
    "Thermal power available for this SG (half of the reactor power): cross-limit"
    annotation (Placement(transformation(extent={{-120,6},{-100,26}})));
  Modelica.Blocks.Interfaces.RealOutput portata_alimento(unit="kg/s") "Requested feedwater flow"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Modelica.Blocks.Continuous.LimPID pid(controllerType=Modelica.Blocks.Types.SimpleController.PI, k=k, Ti=Ti,
    yMax=dm_pid, yMin=-dm_pid, initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=0)
    annotation (Placement(transformation(extent={{-37,66},{-13,90}})));
  Modelica.Blocks.Sources.Constant rif(k=p_rif)
    annotation (Placement(transformation(extent={{-69,71},{-55,85}})));
protected
  Modelica.Blocks.Interfaces.BooleanInput seguiPotenza_int
  annotation (Placement(transformation(extent={{-34,-84},{-26,-76}})));
  Modelica.Blocks.Interfaces.RealInput errore_Tmedia_int(unit="K")
    annotation (Placement(transformation(extent={{-34,-52},{-26,-44}})));
  Modelica.Blocks.Interfaces.RealInput surriscaldamento_int(unit="K")
    annotation (Placement(transformation(extent={{-34,-20},{-26,-12}})));
equation
  connect(surriscaldamento, surriscaldamento_int)
    annotation (Line(points={{-110,-16},{-30,-16}}, color={0,0,127}, thickness=0.25));
  if not usaLimiteSurriscaldamento then
    surriscaldamento_int = surriscaldamento_min;
  end if;
  connect(seguiPotenza, seguiPotenza_int)
    annotation (Line(points={{-110,-80},{-30,-80}}, color={255,0,255}, thickness=0.25));
  connect(errore_Tmedia, errore_Tmedia_int)
    annotation (Line(points={{-110,-48},{-30,-48}}, color={0,0,127}, thickness=0.25));
  if not usaSeguiPotenza then
    seguiPotenza_int = false;
    errore_Tmedia_int = 0;
  end if;
  // Pressure below the reference: steam is missing, the feedwater is increased (positive error: more flow)
  connect(rif.y, pid.u_s)
    annotation (Line(points={{-54.3,78},{-39.4,78}}, color={0,0,127}, thickness=0.25));
  connect(p_vapore, pid.u_m)
    annotation (Line(points={{-110,80},{-85,80},{-85,58},{-25,58},{-25,63.6}}, color={0,0,127}, thickness=0.25));
  portata_alimento = if seguiPotenza_int then min(m_max, max(0,
    (1 + margine_potenza)*max(0, potenza_disponibile)/dh_nom + k_T*errore_Tmedia_int))
    else max(0, min(min(min(m_max, m_progetto), (1 + margine)*max(0, potenza_disponibile)/dh_nom + dm_limite),
      max(0, portata_richiesta + pid.y))
      - k_surriscaldamento*max(0, surriscaldamento_min - surriscaldamento_int));
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Feedwater"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{20,92},{82,-92}}, lineColor={232,243,255}, fillColor={232,243,255}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{22,40},{80,28}}, textColor={0,0,0}, textString="demand + PI"),
      Text(extent={{22,16},{80,4}}, textColor={0,0,0}, textString="limited by"),
      Text(extent={{22,2},{80,-10}}, textColor={0,0,0}, textString="core power"),
      Text(extent={{22,-14},{80,-26}}, textColor={0,0,0}, textString="and superheat"),
      Line(points={{-12,78},{20,78}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-100,48},{20,48}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-100,16},{20,16}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-26,-16},{20,-16}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-26,-48},{20,-48}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-26,-80},{20,-80}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{82,0},{100,0}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash)}),
    Documentation(info="<html>
<p>In a once-through SG the steam produced is the feedwater itself: the feedwater flow sets the steam flow and,
with the primary temperature, the power and the superheat. The steam pressure measures the imbalance between
the steam produced and the steam drawn by the turbine valves: the controller follows the load demand (feedforward
term) and corrects with a PI on the pressure. It replaces the three-element level controller of the reference.</p>
<p>The feedforward term is the <b>demand</b> (turbine load times the nominal flow), not the measured steam
flow as in the three-element controller: in the once-through SG the steam flow depends on the feedwater with the
renewal delay of the tubes (about 18 s), and &quot;feedwater = measured steam&quot; closes a loop with gain about 1 and
delay, poorly damped (oscillations with a period of about 200 s in <code>Examples.RegolazioniIPWR</code>).</p>
<p>The feedforward term scaled to the reference pressure already controls the pressure: with nearly choked valves
the steam is about a*k*p and the demand a*k*p_rif, so feedwater = steam implies p = p_rif. The PI (±5 % of the
nominal flow) only corrects the errors of the valve model.</p>
<p><b>Cross-limit</b> with the reactor power, only against a gross excess of feedwater: the feedwater does not
exceed (1 + margine) P/dh_nom. With a narrow margin (3 %) the limit acted in the transient power dips after
a load reduction, the feedwater fell, the primary heated up, feedback and rods reduced the power further:
the reactor went down to a few MW (reactor and feedwater chasing each other).</p>
<p>The absolute offset <code>dm_limite</code> works in the opposite direction: in a once-through SG the reactor follows the load
because the feedwater cools the primary and the moderator feedback raises the power. With the proportional limit
alone, after a load rejection (crash stop) the reactor went down, the feedwater stayed limited by the low power
and, when the load returned, neither could rise: the turbine valves emptied the SGs (steam at
0.2 MPa) and the rods went fully in. With the offset the feedwater can exceed the power by about 20 % of the
nominal flow; after a scram it stays low anyway (no excessive cooldown of the primary).</p>
<p><b>Superheat limit</b> (<code>usaLimiteSurriscaldamento</code>, A-CTL-14): with the TG in service, below
<code>surriscaldamento_min</code> the feedwater is reduced by <code>k_surriscaldamento</code> per kelvin. On the trip of one
TG the remaining TG takes up to 30 MW, the steam pressure falls and the demand brings the feedwater of its SG to 110 %
of the design flow: at constant mean temperature the module cannot superheat it and the superheat fell below the
trip threshold (scram 68 s after the trip, 2026-09-30). The slow limiter on the mean temperature (A-CTL-09, about 1000 s)
is not enough in a one-minute transient. With less feedwater the pressure falls, the turbine cannot carry the load and the
power management reduces the propulsion.</p>
<p><b>Design cap</b> (<code>m_progetto</code>): with the turbine in service the feedwater does not exceed the design
flow of the module, beyond which the SG does not superheat at the mean-temperature reference (a second limit, upstream of the
superheat one).</p>
<p><b>Runback</b> (<code>usaSeguiPotenza</code>): after the turbine trip the steam goes to the bypass, which holds the
pressure above the reference; the demand (admitted steam) and the PI would bring the feedwater to zero, the SG would stop
removing heat and the rods would shut the reactor down (blackout without hot standby). With the turbine tripped
the feedwater follows the power available to the module, decay heat included, plus a term proportional
to the mean-temperature error (<code>k_T</code>): in the once-through SG a feedwater that removes only the reactor power does not
cool the primary, the mean temperature stays above the no-load reference and the rods shut the reactor down (blackout without
hot standby, 2026-09-29); the U-tube SG of the reference did it by itself with its mass of saturated water.</p>
</html>"));
end FeedwaterControllerOT;
