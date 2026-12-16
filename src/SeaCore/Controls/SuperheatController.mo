within SeaCore.Controls;
block SuperheatController
  "Superheat of the once-through SGs (iPWR): minimum limiter, slowly raises the mean-temperature reference"
  import Modelica.Units.SI;
  parameter SI.TemperatureDifference surriscaldamento_rif = 15
    "Threshold of the limiter: below this superheat the mean temperature rises (at full load the superheat is 35-38 K,
    an outcome of the SG geometry; the trip is at 5 K)";
  parameter Real k(unit="1") = 0.1 "Gain: kelvin of mean temperature per kelvin of superheat error";
  parameter SI.Time Ti = 300 "Integral time (slow with respect to the rod controller)";
  parameter SI.TemperatureDifference dT_max = 10 "Maximum correction of the mean temperature (upwards only)";
  Modelica.Blocks.Interfaces.RealInput surriscaldamento(unit="K")
    "Steam superheat (minimum over the SGs of the TGs in service; the threshold itself to freeze the controller)"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealOutput dT_rif(unit="K") "Correction of the mean-temperature reference"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Modelica.Blocks.Continuous.LimPID pid(controllerType=Modelica.Blocks.Types.SimpleController.PI, k=k, Ti=Ti,
    yMax=dT_max, yMin=0, initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=0)
    annotation (Placement(transformation(extent={{-3,-18},{33,18}})));
  Modelica.Blocks.Sources.Constant rif(k=surriscaldamento_rif)
    annotation (Placement(transformation(extent={{-63,27},{-47,43}})));
equation
  // Low superheat: hotter primary (positive error: higher mean-temperature reference)
  connect(rif.y, pid.u_s)
    annotation (Line(points={{-46.2,35},{-25,35},{-25,0},{-6.6,0}}, color={0,0,127}, thickness=0.25));
  connect(surriscaldamento, pid.u_m)
    annotation (Line(points={{-110,0},{-85,0},{-85,-45},{15,-45},{15,-21.6}}, color={0,0,127}, thickness=0.25));
  connect(pid.y, dT_rif)
    annotation (Line(points={{34.8,0},{110,0}}, color={0,0,127}, thickness=0.25));
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Superheat"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Text(extent={{-95,-66},{95,-80}}, textColor={0,0,0}, textString="low superheat raises the mean-temperature reference")}),
    Documentation(info="<html>
<p>At a given feedwater flow, the superheat grows with the primary temperature: the controller raises the
mean-temperature reference (<code>MeanTemperatureController</code>, input <code>correzione</code>, from 0 to +10 K) when the
superheat falls below the threshold, and the rods bring the reactor to the new temperature. It is slower than the
rod controller, so the two loops do not interfere.</p>
<p><b>Upwards only</b> (decision of 2026-09-29): with the constant mean temperature the superheat grows by itself at
part load; a two-way controller on 25 K would lower the mean temperature and in fact reintroduce a mean-temperature
programme. The limiter is a soft protection far from the trip at 5 K (<code>ProtectionsIPWR</code>).</p>
</html>"));
end SuperheatController;
