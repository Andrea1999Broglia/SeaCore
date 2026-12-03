within SeaCore.Environment;
function gEff "Effective gravitational acceleration at point r (ship frame)"
  extends Modelica.Icons.Function;
  input Modelica.Units.SI.Acceleration g0[3] "Gravity minus acceleration of the origin, in the ship frame";
  input Modelica.Units.SI.AngularVelocity w[3] "Angular velocity of the ship, in the ship frame";
  input Modelica.Units.SI.AngularAcceleration dw[3] "Angular acceleration of the ship, in the ship frame";
  input Modelica.Units.SI.Position r[3] "Point in the ship frame";
  output Modelica.Units.SI.Acceleration g[3] "Effective gravity at point r";
algorithm
  g := g0 - cross(dw, r) - cross(w, cross(w, r));
end gEff;
