within SeaCore.Controls;
block MeanTemperatureController "Control rods: PI on the mean primary temperature, with a mean-temperature programme as a function of the load"
  import Modelica.Units.SI;
  parameter SI.Temperature T_rif = 568.15 "Mean-temperature reference at full load (295 °C)";
  parameter SI.Temperature T_rif_vuoto = 553.15
    "Mean-temperature reference at no load (280 °C: above the saturation at the opening of the bypass, 277.7 °C at 6.2 MPa; at no load the steam goes to the bypass and the reactor stays in hot standby)";
  parameter Boolean programma = false
    "true: T_rif linear in the load between T_rif_vuoto and T_rif (input carico); false: constant T_rif" annotation (Evaluate=true);
  parameter Boolean usaCorrezione = false
    "true: input correzione added to the reference (iPWR: superheat controller)" annotation (Evaluate=true);
  parameter Real k(unit="1/K") = 0.02 "Gain: withdrawal per kelvin of error";
  parameter SI.Time Ti = 60 "Integral time";
  parameter Real z_start(unit="1") = 0.5 "Initial withdrawal (must coincide with that of the core)";
  parameter Boolean usaAntiWindup = false
    "true: PI with back-calculation anti-windup on the command actually applied to the rods (input z_applicato: after the withdrawal prohibit), A-CTL-21; false: MSL LimPID (anti-windup on its own limits only)"
    annotation (Evaluate=true);
  parameter SI.Time T_t = 5 "Tracking time constant of the anti-windup (usaAntiWindup only, A-CTL-21)";
  parameter Boolean usaMismatch = false
    "true: power-mismatch channel (steam flow - reactor power, through a rate compensation) added to the temperature error, as in IRIS (REF-57) and Mutsu (REF-63), A-CTL-22"
    annotation (Evaluate=true);
  parameter SI.TemperatureDifference G_mismatch = 20
    "Temperature-equivalent gain of the power mismatch (K per unit of mismatch; usaMismatch only, A-CTL-22)";
  parameter SI.Time tau_mismatch = 60
    "Time constant of the rate compensation of the mismatch (high pass: no steady-state influence; usaMismatch only, A-CTL-22)";
  Modelica.Blocks.Interfaces.RealInput T_media(unit="K") "Mean primary temperature (inlet + outlet)/2"
    annotation (Placement(transformation(extent={{-120,70},{-100,90}})));
  Modelica.Blocks.Interfaces.RealInput carico(unit="1") if programma "Turbine load (0 at no load, 1 at full load)"
    annotation (Placement(transformation(extent={{-120,6},{-100,26}})));
  Modelica.Blocks.Interfaces.RealInput correzione(unit="K") if usaCorrezione "Additive correction of the reference"
    annotation (Placement(transformation(extent={{-120,38},{-100,58}})));
  Modelica.Blocks.Interfaces.RealInput z_applicato(unit="1") if usaAntiWindup
    "Withdrawal actually commanded to the rod drive (after the withdrawal prohibit; z_cmd if nothing limits it)"
    annotation (Placement(transformation(extent={{-120,-90},{-100,-70}})));
  Modelica.Blocks.Interfaces.RealInput vapore(unit="1") if usaMismatch "Total steam flow / nominal (load demand)"
    annotation (Placement(transformation(extent={{-120,-26},{-100,-6}})));
  Modelica.Blocks.Interfaces.RealInput potenza(unit="1") if usaMismatch "Reactor power / nominal (neutron flux)"
    annotation (Placement(transformation(extent={{-120,-58},{-100,-38}})));
  Modelica.Blocks.Interfaces.RealOutput z_cmd(unit="1") "Commanded rod withdrawal"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Modelica.Blocks.Continuous.LimPID pid(controllerType=Modelica.Blocks.Types.SimpleController.PI, k=k, Ti=Ti,
    yMax=1, yMin=0, initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=z_start)
    annotation (Placement(transformation(extent={{27,21},{53,47}})));
  SeaCore.Controls.PIAntiWindup aw(k=k, Ti=Ti, T_t=T_t, yMax=1, yMin=0, y_start=z_start) if usaAntiWindup
    "PI with anti-windup on the applied command"
    annotation (Placement(transformation(extent={{27,-55},{53,-29}})));
  Modelica.Blocks.Sources.RealExpression errore(y=T_rif_attuale + dT_mismatch - T_media) if usaAntiWindup "Control error"
    annotation (Placement(transformation(extent={{-9,-49},{9,-35}})));
  Modelica.Blocks.Math.Feedback mismatch if usaMismatch "Steam flow - reactor power"
    annotation (Placement(transformation(extent={{-80,-24},{-64,-8}})));
  Modelica.Blocks.Continuous.TransferFunction filtroMismatch(b={tau_mismatch, 0}, a={tau_mismatch, 1},
    initType=Modelica.Blocks.Types.Init.SteadyState) if usaMismatch "Rate compensation: tau s/(1 + tau s)"
    annotation (Placement(transformation(extent={{-54,-24},{-38,-8}})));
  SI.Temperature T_rif_attuale "Mean-temperature reference in use";
  SI.TemperatureDifference dT_mismatch "Temperature-equivalent mismatch added to the error (0 without usaMismatch)";
protected
  Modelica.Blocks.Interfaces.RealInput mismatch_int(unit="1")
  annotation (Placement(transformation(extent={{-29,-20},{-21,-12}})));
  Modelica.Blocks.Interfaces.RealInput carico_int(unit="1")
    annotation (Placement(transformation(extent={{-79,12},{-71,20}})));
  Modelica.Blocks.Interfaces.RealInput correzione_int(unit="K")
    annotation (Placement(transformation(extent={{-79,44},{-71,52}})));
equation
  connect(carico, carico_int)
    annotation (Line(points={{-110,16},{-75,16}}, color={0,0,127}, thickness=0.25));
  connect(correzione, correzione_int)
    annotation (Line(points={{-110,48},{-75,48}}, color={0,0,127}, thickness=0.25));
  if not usaCorrezione then
    correzione_int = 0;
  end if;
  if not programma then
    carico_int = 1;
  end if;
  connect(vapore, mismatch.u1)
    annotation (Line(points={{-110,-16},{-78.4,-16}}, color={0,0,127}, thickness=0.25));
  connect(potenza, mismatch.u2)
    annotation (Line(points={{-110,-48},{-72,-48},{-72,-22.4}}, color={0,0,127}, thickness=0.25));
  connect(mismatch.y, filtroMismatch.u)
    annotation (Line(points={{-64.8,-16},{-55.6,-16}}, color={0,0,127}, thickness=0.25));
  connect(filtroMismatch.y, mismatch_int)
    annotation (Line(points={{-37.2,-16},{-25,-16}}, color={0,0,127}, thickness=0.25));
  if not usaMismatch then
    mismatch_int = 0;
  end if;
  dT_mismatch = G_mismatch*mismatch_int;
  T_rif_attuale = (if programma then T_rif_vuoto + (T_rif - T_rif_vuoto)*min(1, max(0, carico_int)) else T_rif) + correzione_int;
  pid.u_s = T_rif_attuale + dT_mismatch;
  connect(T_media, pid.u_m)
    annotation (Line(points={{-110,80},{-90,80},{-90,62},{14,62},{14,8},{40,8},{40,18.4}}, color={0,0,127}, thickness=0.25));
  if usaAntiWindup then
    connect(errore.y, aw.e)
      annotation (Line(points={{9.9,-42},{25.7,-42}}, color={0,0,127}, thickness=0.25));
    connect(z_applicato, aw.y_applicato)
      annotation (Line(points={{-110,-80},{40,-80},{40,-56.3}}, color={0,0,127}, thickness=0.25));
    connect(aw.y, z_cmd)
      annotation (Line(points={{54.3,-42},{75,-42},{75,0},{110,0}}, color={0,0,127}, thickness=0.25));
  else
    connect(pid.y, z_cmd)
      annotation (Line(points={{54.3,34},{75,34},{75,0},{110,0}}, color={0,0,127}, thickness=0.25));
  end if;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="T mean"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Ellipse(extent={{-8,42},{8,26}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-6,41},{6,27}}, textColor={0,0,127}, textString="+"),
      Text(extent={{-38,60},{10,50}}, textColor={0,0,0}, textString="reference"),
      Line(points={{-71,48},{-40,48},{-40,36},{-8,36}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-71,16},{-40,16},{-40,32},{-8,32}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-21,-16},{0,-16},{0,26}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{8,34},{24,34}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash)}),
    Documentation(info="<html>
<p>Mean temperature above the reference: the rods go in (z decreases). The rod speed is limited by the
core (<code>ControlRods</code>).</p>
<p>With <code>usaAntiWindup=true</code> the PI is <code>PIAntiWindup</code>: its integral follows the command actually
applied to the rods (input <code>z_applicato</code>, the output of the withdrawal prohibit), so that while the prohibit
holds the rods the controller does not accumulate a withdrawal demand and does not release it at full rod speed when
the prohibit drops (R-L5-4). Without a downstream limit z_applicato = z_cmd and the controller is the same PI.</p>
<p>With <code>usaMismatch=true</code> a power-mismatch signal (total steam flow minus reactor power, both per unit
of nominal) passes through a rate compensation &tau; s/(1 + &tau; s) and is added to the temperature error with the
gain G_mismatch (K per unit). The rate compensation removes any steady-state influence (the mean temperature still
settles on the reference), while in a fast transient the rods follow the power balance before the mean temperature
moves: a reactor power rising above the steam flow inserts the rods even while the primary is still cold. This is the
structure of the IRIS rod control (REF-57: power mismatch through a rate compensation filter, then a power-dependent
gain, here constant) and of Mutsu (REF-63: rods on the mean temperature and on the reactor power - steam flow mismatch).</p>
<p>With <code>programma=true</code> the reference grows linearly with the turbine load, as in PWRs
(sliding mean-temperature programme): with a constant mean temperature the steam pressure at no load would rise to the
saturation of the mean temperature (about 8 MPa at 295 °C), beyond the opening of the bypass, and the heat would end up in the condenser.</p>
<p>The no-load value must stay above the saturation at the opening pressure of the bypass (277.7 °C at 6.2 MPa). With
276 °C the primary could not reach the reference when the steam goes only to the bypass (blackout): the controller
inserted the rods fully and the reactor shut down without a scram. With 280 °C it stays in hot standby with
fission active (about 7 MW in the blackout).</p>
</html>"));
end MeanTemperatureController;
