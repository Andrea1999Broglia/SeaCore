within SeaCore.Controls;
block SGLevelController "Three-element SG level control: steam-flow feedforward plus PI on the level"
  import Modelica.Units.SI;
  parameter SI.Length livello_rif = 1.5 "Reference level";
  parameter Real k(unit="kg/(s.m)") = 5
    "Gain on the level. The subcooled feedwater condenses steam in the dome: +1 kg/s of feedwater immediately lowers the
     level by about 5 cm (inverse response); with k = 5 the loop gain on this effect stays about 0.27";
  parameter SI.Time Ti = 600 "Integral time (slow correction; the work is done by the steam-flow feedforward)";
  Modelica.Blocks.Interfaces.RealInput livello(unit="m")
    annotation (Placement(transformation(extent={{-120,40},{-100,60}})));
  Modelica.Blocks.Interfaces.RealInput portata_vapore(unit="kg/s") "Steam flow (third element: feedforward)"
    annotation (Placement(transformation(extent={{-120,-60},{-100,-40}})));
  Modelica.Blocks.Interfaces.RealOutput portata_alimento(unit="kg/s") "Requested feedwater flow"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Modelica.Blocks.Continuous.LimPID pid(controllerType=Modelica.Blocks.Types.SimpleController.PI, k=k, Ti=Ti,
    yMax=40, yMin=-40, initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=0);
  Modelica.Blocks.Sources.Constant rif(k=livello_rif);
equation
  connect(rif.y, pid.u_s);
  connect(livello, pid.u_m);
  portata_alimento = max(0, portata_vapore + pid.y);
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="SG level"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Feedwater = steam + PI(level). The steam-flow feedforward keeps the controller from chasing the
shrink &amp; swell with the wrong feedwater; the (slow) PI corrects the level at steady state.</p>
</html>"));
end SGLevelController;
