within SeaCore.Environment;
model ShipMotion "Ship motion (roll, pitch, heave) and effective gravity; to be used as 'inner nave'"
  import Modelica.Units.SI;
  import Modelica.Constants.pi;

  parameter SI.Acceleration g = Modelica.Constants.g_n "Gravitational acceleration";
  parameter Boolean use_input = false
    "true: motions from external signals (2nd-order filtered); false: parametric sinusoids";

  parameter SI.Angle rollio0 = 0 "Static heel (rotation about x)";
  parameter SI.Angle beccheggio0 = 0 "Static trim (rotation about y)";

  parameter SI.Angle rollio_amp = 0 "Roll amplitude" annotation (Dialog(group="Sinusoids", enable=not use_input));
  parameter SI.Time rollio_T = 10 "Roll period" annotation (Dialog(group="Sinusoids", enable=not use_input));
  parameter SI.Angle rollio_fase = 0 "Roll phase" annotation (Dialog(group="Sinusoids", enable=not use_input));
  parameter SI.Angle beccheggio_amp = 0 "Pitch amplitude" annotation (Dialog(group="Sinusoids", enable=not use_input));
  parameter SI.Time beccheggio_T = 7 "Pitch period" annotation (Dialog(group="Sinusoids", enable=not use_input));
  parameter SI.Angle beccheggio_fase = 0 "Pitch phase" annotation (Dialog(group="Sinusoids", enable=not use_input));
  parameter SI.Acceleration sussulto_amp = 0 "Amplitude of the vertical acceleration (heave)" annotation (Dialog(group="Sinusoids", enable=not use_input));
  parameter SI.Time sussulto_T = 8 "Heave period" annotation (Dialog(group="Sinusoids", enable=not use_input));
  parameter SI.Angle sussulto_fase = 0 "Heave phase" annotation (Dialog(group="Sinusoids", enable=not use_input));

  parameter SI.Frequency f_filtro = 2
    "Natural frequency of the filter on the external signals (gives their first and second derivatives)"
    annotation (Dialog(group="External signals", enable=use_input));

  Modelica.Blocks.Interfaces.RealInput rollio_in(unit="rad") if use_input "Roll angle (added to rollio0)"
    annotation (Placement(transformation(extent={{-120,50},{-100,70}})));
  Modelica.Blocks.Interfaces.RealInput beccheggio_in(unit="rad") if use_input "Pitch angle (added to beccheggio0)"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealInput sussulto_in(unit="m/s2") if use_input "Vertical acceleration of the origin (earth frame)"
    annotation (Placement(transformation(extent={{-120,-70},{-100,-50}})));

  SI.Angle phi "Roll angle";
  SI.AngularVelocity dphi "Roll rate";
  SI.AngularAcceleration ddphi "Roll acceleration";
  SI.Angle theta "Pitch angle";
  SI.AngularVelocity dtheta "Pitch rate";
  SI.AngularAcceleration ddtheta "Pitch acceleration";
  SI.Acceleration a_z "Vertical acceleration of the origin (earth frame, positive upwards)";

  SI.Acceleration g0[3] "Gravity minus acceleration of the origin, in the ship frame";
  SI.AngularVelocity w[3] "Angular velocity, in the ship frame";
  SI.AngularAcceleration dw[3] "Angular acceleration, in the ship frame";

protected
  Modelica.Blocks.Interfaces.RealInput rollio_int "Internal connection of the optional signal";
  Modelica.Blocks.Interfaces.RealInput beccheggio_int "Internal connection of the optional signal";
  Modelica.Blocks.Interfaces.RealInput sussulto_int "Internal connection of the optional signal";
  constant Real zeta = 1 "Filter damping (critical)";
  parameter SI.AngularFrequency wf = 2*pi*f_filtro;
  Real sphi = sin(phi);
  Real cphi = cos(phi);
  Real sth = sin(theta);
  Real cth = cos(theta);

initial equation
  if use_input then
    phi = rollio0 + rollio_int;
    dphi = 0;
    theta = beccheggio0 + beccheggio_int;
    dtheta = 0;
  end if;

equation
  connect(rollio_in, rollio_int);
  connect(beccheggio_in, beccheggio_int);
  connect(sussulto_in, sussulto_int);
  if not use_input then
    rollio_int = 0;
    beccheggio_int = 0;
    sussulto_int = 0;
  end if;

  if use_input then
    // 2nd-order filter: gives smooth angles and their derivatives
    der(phi) = dphi;
    der(dphi) = ddphi;
    ddphi = wf^2*(rollio0 + rollio_int - phi) - 2*zeta*wf*dphi;
    der(theta) = dtheta;
    der(dtheta) = ddtheta;
    ddtheta = wf^2*(beccheggio0 + beccheggio_int - theta) - 2*zeta*wf*dtheta;
    a_z = sussulto_int;
  else
    phi = rollio0 + rollio_amp*sin(2*pi*time/rollio_T + rollio_fase);
    dphi = rollio_amp*(2*pi/rollio_T)*cos(2*pi*time/rollio_T + rollio_fase);
    ddphi = -rollio_amp*(2*pi/rollio_T)^2*sin(2*pi*time/rollio_T + rollio_fase);
    theta = beccheggio0 + beccheggio_amp*sin(2*pi*time/beccheggio_T + beccheggio_fase);
    dtheta = beccheggio_amp*(2*pi/beccheggio_T)*cos(2*pi*time/beccheggio_T + beccheggio_fase);
    ddtheta = -beccheggio_amp*(2*pi/beccheggio_T)^2*sin(2*pi*time/beccheggio_T + beccheggio_fase);
    a_z = sussulto_amp*sin(2*pi*time/sussulto_T + sussulto_fase);
  end if;

  // Attitude: R = Ry(theta)*Rx(phi) (ship frame -> earth frame, yaw neglected).
  // g0 = R^T*{0, 0, -(g + a_z)}
  g0 = (g + a_z)*{sth, -cth*sphi, -cth*cphi};
  // Angular velocity in the ship frame (Euler angles Y-X, zero yaw)
  w = {dphi, dtheta*cphi, -dtheta*sphi};
  dw = {ddphi, ddtheta*cphi - dtheta*sphi*dphi, -ddtheta*sphi - dtheta*cphi*dphi};

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Polygon(points={{-95,10},{95,10},{70,-45},{-80,-45},{-95,10}}, lineColor={0,0,0}, fillColor={60,80,120}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-82,45},{-55,10}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-48,40},{-28,10}}, lineColor={0,0,0}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-27,40},{-7,10}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-6,30},{14,10}}, lineColor={0,0,0}, fillColor={255,200,60}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{15,40},{35,10}}, lineColor={0,0,0}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{36,30},{56,10}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{57,22},{77,10}}, lineColor={0,0,0}, fillColor={255,200,60}, fillPattern=FillPattern.Solid),
      Line(points={{-100,-63},{-87.5,-47},{-75,-63},{-62.5,-47},{-50,-63},{-37.5,-47},{-25,-63},{-12.5,-47},{0,-63},{12.5,-47},{25,-63},{37.5,-47},{50,-63},{62.5,-47},{75,-63},{87.5,-47},{100,-63}}, color={0,127,255}, thickness=0.5, smooth=Smooth.Bezier),
      Line(points={{-50,70},{0,90},{50,70}}, color={191,0,0}, thickness=0.75, smooth=Smooth.Bezier, arrow={Arrow.None,Arrow.Filled}),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,16}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Polygon(points={{-95,10},{95,10},{70,-45},{-80,-45},{-95,10}}, lineColor={0,0,0}, fillColor={60,80,120}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-82,45},{-55,10}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-48,40},{-28,10}}, lineColor={0,0,0}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-27,40},{-7,10}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-6,30},{14,10}}, lineColor={0,0,0}, fillColor={255,200,60}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{15,40},{35,10}}, lineColor={0,0,0}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{36,30},{56,10}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{57,22},{77,10}}, lineColor={0,0,0}, fillColor={255,200,60}, fillPattern=FillPattern.Solid),
      Line(points={{-100,-63},{-87.5,-47},{-75,-63},{-62.5,-47},{-50,-63},{-37.5,-47},{-25,-63},{-12.5,-47},{0,-63},{12.5,-47},{25,-63},{37.5,-47},{50,-63},{62.5,-47},{75,-63},{87.5,-47},{100,-63}}, color={0,127,255}, thickness=0.5, smooth=Smooth.Bezier),
      Line(points={{-50,70},{0,90},{50,70}}, color={191,0,0}, thickness=0.75, smooth=Smooth.Bezier, arrow={Arrow.None,Arrow.Filled}),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Imposed roll, pitch and heave", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="g_eff(r) = g0 - dω/dt × r - ω × (ω × r)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="read by every pipe, volume and pressurizer", horizontalAlignment=TextAlignment.Left)}),
    defaultComponentName="nave", defaultComponentPrefixes="inner",
    missingInnerMessage="'inner SeaCore.Environment.ShipMotion nave' is missing: add it at the top level of the model.",
    Documentation(info="<html>
<p>Provides <code>g0</code>, <code>w</code>, <code>dw</code> to the components that declare
<code>outer ShipMotion nave</code>; the effective gravity at point r is obtained with
<code>Environment.gEff(nave.g0, nave.w, nave.dw, r)</code>.</p>
<p>Conventions: roll phi positive about +x (bow), pitch theta positive about +y (port).
With theta &gt; 0 the bow goes down. Attitude R = Ry(theta)*Rx(phi), yaw neglected.</p>
</html>"));
end ShipMotion;
