within SeaCore.Electrical.Components;
model EmergencyDiesel "Emergency diesel generator set: spinning at no load, it connects to the switchboard after the start-up delay"
  import Modelica.Units.SI;
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid() "Grid data";
  parameter SI.Power P_max = 8e6 "Maximum power";
  parameter SI.Inertia J = 300 "Inertia of engine and alternator (referred to 3600 rpm)";
  parameter Real statismo(unit="1") = 0.04 "Governor droop";
  parameter SI.Time T_motore = 3 "Time constant of the engine response";
  parameter SI.Time ritardo = 10 "Delay between the start command and the closing of the breaker";
  parameter SI.Time Ti = 20 "Integral time of the governor (frequency restoration, slow isochronous)";
  parameter Boolean inParallelo = false
    "true: breaker always closed, droop only (at 60 Hz it delivers nothing: it takes the load when the frequency falls)"
    annotation (Evaluate=true);

  Modelica.Electrical.Analog.Interfaces.PositivePin p
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));
  Modelica.Electrical.Analog.Interfaces.NegativePin n
    annotation (Placement(transformation(extent={{-10,-110},{10,-90}})));
  Modelica.Blocks.Interfaces.BooleanInput avvio "Start command (latched)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=180, origin={110,0})));

  SeaCore.Electrical.Components.Generator gen(dr=dr)
    annotation (Placement(transformation(extent={{-22,-22},{22,22}})));
  Modelica.Mechanics.Rotational.Components.Inertia rotore(J=J, w(start=dr.w_TG, fixed=true))
    annotation (Placement(transformation(extent={{-54,-14},{-26,14}})));
  Modelica.Mechanics.Rotational.Sources.Torque motore
    annotation (Placement(transformation(extent={{-89,-14},{-61,14}})));
  Modelica.Electrical.Analog.Ideal.IdealClosingSwitch interruttore(Ron=1e-4, Goff=1e-6)
    annotation (Placement(transformation(extent={{-12,-12},{12,12}}, rotation=90, origin={0,60})));
  SI.Power P_motore(start=0, fixed=true) "Diesel engine power";
  Real x(start=0, fixed=true) "Integral of the governor";
  discrete SI.Time t_avvio(start=1e9, fixed=true);
  Boolean collegato = inParallelo or time >= t_avvio + ritardo "Breaker closed";

equation
  when avvio then
    t_avvio = time;
  end when;
  der(x) = if collegato and not inParallelo then (dr.w_TG - rotore.w)/dr.w_TG/Ti else 0;
  T_motore*der(P_motore) = min(P_max, max(0, P_max*((dr.w_TG - rotore.w)/(statismo*dr.w_TG) + x))) - P_motore;
  motore.tau = P_motore/max(rotore.w, 1);
  connect(motore.flange, rotore.flange_a)
    annotation (Line(points={{-61,0},{-54,0}}, color={0,0,0}, thickness=0.5));
  connect(rotore.flange_b, gen.flange)
    annotation (Line(points={{-26,0},{-22,0}}, color={0,0,0}, thickness=0.5));
  connect(gen.p, interruttore.p)
    annotation (Line(points={{22,8.8},{40,8.8},{40,35},{0,35},{-0,48}}, color={0,0,255}, thickness=0.5));
  connect(interruttore.n, p)
    annotation (Line(points={{0,72},{0,100}}, color={0,0,255}, thickness=0.5));
  connect(gen.n, n)
    annotation (Line(points={{0,-22},{0,-100}}, color={0,0,255}, thickness=0.5));
  interruttore.control = collegato;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{0,80},{0,100}}, color={0,0,255}, thickness=0.5),
      Line(points={{0,-80},{0,-100}}, color={0,0,255}, thickness=0.5),
      Ellipse(extent={{-80,80},{80,-80}}, lineColor={0,0,0}, fillColor={255,225,170}, fillPattern=FillPattern.Solid),
      Text(extent={{-60,45},{60,-45}}, textColor={0,0,0}, textString="DG", textStyle={TextStyle.Bold}),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}})),
    Documentation(info="<html>
<p>With <code>inParallelo=true</code> the diesel stays connected to the switchboard at zero power (60 Hz) and takes the load
by droop when the frequency falls, without a voltage gap. Otherwise it spins at no load at nominal speed; on the start command the breaker closes after
<code>ritardo</code> (start-up and synchronisation time). Then the governor (droop plus slow integral)
brings the power up to P_max with time constant T_motore.</p>
</html>"));
end EmergencyDiesel;
