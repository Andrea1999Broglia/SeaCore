within SeaCore.Controls;
block RodWithdrawalBlock
  "Rod withdrawal prohibit on high start-up rate: between n_min and n_max the commanded withdrawal cannot exceed the present rod position (insertion stays allowed)"
  parameter Real sur_max(unit="1/min") = 1.5 "Start-up rate above which withdrawal is prohibited (decades per minute)";
  parameter Real sur_rilascio(unit="1/min") = 1.0 "Start-up rate below which withdrawal is allowed again (hysteresis)";
  parameter Real n_min(unit="1") = 1e-6 "Lower bound of the active power range (10^-4 % of full power)";
  parameter Real n_max(unit="1") = 0.15 "Upper bound of the active power range (15 % of full power)";
  parameter Modelica.Units.SI.Time T_filtro = 2
    "Time constant of the start-up rate channel (first-order lag; rate modules of PWR nuclear instrumentation: at least 2 s)";
  Modelica.Blocks.Interfaces.RealInput n(unit="1") "Relative fission power"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={-40,110})));
  Modelica.Blocks.Interfaces.RealInput z(unit="1") "Present rod withdrawal"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={40,110})));
  Modelica.Blocks.Interfaces.RealInput z_cmd_in(unit="1") "Withdrawal commanded by the rod controller"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealOutput z_cmd(unit="1") "Withdrawal commanded to the rod drive"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Real sur(unit="1/min") = 60/log(10)*der(n)/max(n, n_min) "Instantaneous start-up rate (decades per minute)";
  Real sur_misurato(unit="1/min", start=0, fixed=true) "Start-up rate seen by the channel (filtered), used by the prohibit";
  Boolean blocco(start=false, fixed=true) "Withdrawal prohibited";
equation
  T_filtro*der(sur_misurato) = sur - sur_misurato;
  blocco = n > n_min and n < n_max and (sur_misurato > sur_max or pre(blocco) and sur_misurato > sur_rilascio);
  z_cmd = if blocco then min(z_cmd_in, z) else z_cmd_in;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Rod block"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-6}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Rod block"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Rod withdrawal prohibit", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="block if the filtered start-up rate > limit,", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="until it falls below the release value", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="blocked: z_cmd = min(z_cmd, z)", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Regulating-rod withdrawal prohibit on high start-up rate, as in the Palisades PWR (REF-105: UFSAR Chapter 7,
Table 7-2 \"Regulating rods withdrawal interlocks\", high start-up rate between 10<sup>-4</sup> % and 15 % of full
power; Table 7-3, rate-of-change-of-power pretrip and rod withdrawal prohibit at 1.5 decades per minute, bypassed
below 10<sup>-4</sup> % and above 15 %). Start-up rate SUR = 60/ln(10) (dn/dt)/n; 1.5 decades per minute is a
period of about 17 s. Withdrawal is allowed again below 1.0 decade per minute (hysteresis, a modelling choice to
avoid chattering at the threshold). While the prohibit is active the command is limited to the present position:
the drive can insert the rods but not withdraw them; the controller itself is not frozen.</p>
<p>The prohibit acts on the start-up rate seen by the measuring channel, a first-order lag of the instantaneous value
with time constant <code>T_filtro</code>. The instantaneous SUR contains the prompt response of the kinetics to the
rod motion itself (with Lambda = 2e-5 s it follows the rod reactivity within milliseconds): stopping the rods lowers
it by about as much as the hysteresis, so that an unfiltered prohibit chatters every few milliseconds and does not
hold the rods (R-CS-6). The default of 2 s is the minimum time constant of the rate modules of the power-range channels
of Westinghouse PWRs, a Technical Specification requirement (REF-106, REF-107); the source and wide-range start-up
rate channel of REF-105 is assumed to be of the same order (assumption A-CTL-18).</p>
</html>"));
end RodWithdrawalBlock;
