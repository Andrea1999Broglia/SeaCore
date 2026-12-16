within SeaCore.Controls;
block BatteryManagement
  "Load levelling with a battery: the TGs take a rate-limited version of the switchboard load, the battery the difference"
  import Modelica.Units.SI;
  parameter SI.Time T_misura = 0.2 "Time constant of the measurement of the switchboard load (converter control)";
  parameter Real dP_max(unit="W/s") = 5e6/60 "Maximum rate of change of the load given to the TGs (5 MW/min)";
  parameter SI.Time T_inseguimento = 5 "Time constant with which the load of the TGs follows the switchboard load within the ramp";
  parameter SI.Energy E_nom = 10*3.6e9 "Nominal energy of the battery";
  parameter Real SOC_rif(unit="1") = 0.5 "State of charge kept in steady operation";
  parameter SI.Time T_ricarica = 1800 "Time constant of the restoration of the state of charge";
  parameter SI.Power P_ricarica_max = 3e6 "Maximum power for the restoration of the state of charge";
  parameter SI.Time T_antiwindup = 1 "Time constant with which the load of the TGs takes what the battery cannot give or take";

  Modelica.Blocks.Interfaces.RealInput P_carichi(unit="W") "Switchboard load to level (propulsion, hotel, auxiliaries)"
    annotation (Placement(transformation(extent={{-120,-70},{-100,-50}})));
  Modelica.Blocks.Interfaces.RealInput SOC(unit="1") "State of charge of the battery"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealInput P_rete(unit="W") "Power actually given by the battery"
    annotation (Placement(transformation(extent={{-120,50},{-100,70}})));
  Modelica.Blocks.Interfaces.RealOutput P_rif(unit="W") "Power requested to the battery (positive in discharge)"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));

  SI.Power P_misurato(start=0) "Measured switchboard load";
  SI.Power P_TG(start=0) "Load assigned to the TGs";
  SI.Power P_ricarica = min(P_ricarica_max, max(-P_ricarica_max, E_nom*(SOC_rif - SOC)/T_ricarica))
    "Power to restore the state of charge (positive in charge)";
initial equation
  P_misurato = P_carichi;
  P_TG = P_carichi;
equation
  T_misura*der(P_misurato) = P_carichi - P_misurato;
  der(P_TG) = min(dP_max, max(-dP_max, (P_misurato + P_ricarica - P_TG)/T_inseguimento))
    + (P_misurato - P_rete - P_TG)/T_antiwindup;
  P_rif = P_misurato - P_TG;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Levelling"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-6}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Levelling"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Load levelling", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="P_TG follows the load with a limited rate", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="P_ref = measured load - P_TG", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="anti-windup on the power really delivered", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>The load assigned to the TGs, <code>P_TG</code>, follows the measured switchboard load (plus the power that
restores the state of charge) with time constant <code>T_inseguimento</code>, but no faster than
<code>dP_max</code>; the battery is asked the difference. When the battery is at its rating or at a limit of the state
of charge, the anti-windup term brings <code>P_TG</code> to what the TGs are actually taking, so the battery takes
over again as soon as it can. Through the speed governors the TGs, and through the turbine admission the reactor, see
the slow part of the load only (A-CTL-20). The switchboard load must not include the battery itself, and the
measurement lag keeps the algebraic loops of the switchboard out of the controller.</p>
</html>"));
end BatteryManagement;
