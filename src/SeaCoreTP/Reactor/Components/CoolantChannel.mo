within SeaCoreTP.Reactor.Components;
model CoolantChannel "TANDEM core channel (Flow1DFV_LiquidCoolant, unchanged) with the static head of the ship's effective gravity"
  extends SeaCoreTP.ThermalHydraulics.ShipFlow1DFV(redeclare
    TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.BaseClasses.Flow1DFV_LiquidCoolant tubo(
      redeclare package Medium = Medium, final H=0));
  TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.Interfaces.Moderation coolant
    "Moderator temperatures for the feedback (mean, inlet, outlet)"
    annotation (Placement(transformation(extent={{50,-60},{70,-40}})));
equation
  connect(coolant, tubo.coolant);
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,40},{100,-40}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.HorizontalCylinder),
      Line(points={{-55,0},{55,0}}, color={255,255,255}, thickness=1, arrow={Arrow.None,Arrow.Filled}),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>The coolant channel of the TANDEM core, <code>Flow1DFV_LiquidCoolant</code> (a ThermoPower <code>Flow1DFV</code> that
also gives the moderator temperatures), inside <code>ShipFlow1DFV</code>: the static head comes from the ship's effective
gravity (TP-D-08, A-TP-TH-01).</p>
</html>"));
end CoolantChannel;
