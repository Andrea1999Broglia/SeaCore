within SeaCore.Propulsion.Components;
function propeller4Q "Thrust and torque of a B-series propeller in four quadrants (simplified model)"
  extends Modelica.Icons.Function;
  input Real n(unit="1/s") "Revolutions per second (negative: reverse rotation)";
  input Modelica.Units.SI.Velocity Va "Advance speed at the propeller (positive ahead)";
  input Modelica.Units.SI.Density rho "Water density";
  input Modelica.Units.SI.Diameter D;
  input Real PD;
  input Real EAR;
  input Real Z;
  input Real J_lim = 1.0 "Beyond this J (and below J = 0) the curves are extended linearly";
  input Real alfaT = 0.65 "Thrust reduction in reverse rotation";
  input Real alfaQ = 0.75 "Torque reduction in reverse rotation";
  output Modelica.Units.SI.Force T "Thrust (positive ahead)";
  output Modelica.Units.SI.Torque Q "Absorbed torque (positive if it opposes a positive rotation)";
protected
  Real nn = abs(n);
  Real Vr "Advance speed seen by the propeller in its direction of rotation";
  Real KT;
  Real KQ;
  Real dKT;
  Real dKQ;
  Real FT "n^2 KT(J), written without dividing by n";
  Real FQ "n^2 KQ(J)";
algorithm
  Vr := if n >= 0 then Va else -Va;
  if Vr < 0 then
    (KT, KQ, dKT, dKQ) := bSeriesCoefficients(0, PD, EAR, Z);
    FT := KT*nn^2 + dKT*Vr*nn/D;
    FQ := KQ*nn^2 + dKQ*Vr*nn/D;
  elseif Vr >= J_lim*nn*D then
    (KT, KQ, dKT, dKQ) := bSeriesCoefficients(J_lim, PD, EAR, Z);
    FT := (KT - dKT*J_lim)*nn^2 + dKT*Vr*nn/D;
    FQ := (KQ - dKQ*J_lim)*nn^2 + dKQ*Vr*nn/D;
  else
    (KT, KQ, dKT, dKQ) := bSeriesCoefficients(Vr/(nn*D), PD, EAR, Z);
    FT := KT*nn^2;
    FQ := KQ*nn^2;
  end if;
  T := rho*D^4*FT*(if n >= 0 then 1 else -alfaT);
  Q := rho*D^5*FQ*(if n >= 0 then 1 else -alfaQ);
  annotation (Documentation(info="<html>
<p>First quadrant (n &gt;= 0, 0 &lt;= J &lt;= J_lim): B-series polynomials. For J &lt; 0 and J &gt; J_lim the curves are
extended linearly, writing n^2 K(J) = K0 n^2 + K' Va n/D: thrust and torque go to zero continuously for n -&gt; 0.
In reverse rotation (n &lt; 0, astern and stopping) the same curves are used with the advance speed
reversed, reduced by the factors alfaT and alfaQ (assumption: the blades work with the back and the trailing edge ahead).
It is a simplification of the four-quadrant data of Van Lammeren (1969).</p>
</html>"));
end propeller4Q;
