within SeaCore.Electrical.Components;
model PowerLoad "Constant active-power load on the switchboard (i = P/v)"
  import Modelica.Units.SI;
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid() "Grid data";
  parameter Boolean use_P_in = false "true: power from the connector P_in" annotation (Evaluate=true);
  parameter SI.Power P = 0 "Absorbed power (if use_P_in = false)";

  Modelica.Electrical.Analog.Interfaces.PositivePin p;
  Modelica.Electrical.Analog.Interfaces.NegativePin n;
  Modelica.Blocks.Interfaces.RealInput P_in(unit="W") if use_P_in "Absorbed power";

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
end PowerLoad;
