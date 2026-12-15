within SeaCore.Electrical.Components;
model PowerLoad "Constant active-power load on the switchboard (i = P/v)"
  import Modelica.Units.SI;
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid() "Grid data";
  parameter Boolean use_P_in = false "true: power from the connector P_in" annotation (Evaluate=true);
  parameter SI.Power P = 0 "Absorbed power (if use_P_in = false)";

  Modelica.Electrical.Analog.Interfaces.PositivePin p
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));
  Modelica.Electrical.Analog.Interfaces.NegativePin n
    annotation (Placement(transformation(extent={{-10,-110},{10,-90}})));
  Modelica.Blocks.Interfaces.RealInput P_in(unit="W") if use_P_in "Absorbed power"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=180, origin={110,0})));

  SI.Voltage v = p.v - n.v;
  SI.Power P_assorbita = v*p.i "Absorbed power";
protected
  Modelica.Blocks.Interfaces.RealInput P_int(unit="W");
  constant SI.Voltage v_small = 100 "Regularisation with the switchboard dead";
equation
  connect(P_in, P_int);
  if not use_P_in then
    P_int = P;
  end if;
  p.i = P_int*v/(v^2 + v_small^2);
  p.i + n.i = 0;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{0,60},{0,100}}, color={0,0,255}, thickness=0.5),
      Line(points={{0,-60},{0,-100}}, color={0,0,255}, thickness=0.5),
      Rectangle(extent={{-60,60},{60,-60}}, lineColor={0,0,0}, fillColor={255,245,225}, fillPattern=FillPattern.Solid),
      Text(extent={{-45,35},{45,-35}}, textColor={0,0,0}, textString="P", textStyle={TextStyle.Bold}),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}));
end PowerLoad;
