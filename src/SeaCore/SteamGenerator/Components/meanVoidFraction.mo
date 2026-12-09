within SeaCore.SteamGenerator.Components;
function meanVoidFraction "Mean void fraction in the riser with quality linear along the height (Åström-Bell), and its derivative with respect to the outlet quality"
  extends Modelica.Icons.Function;
  input Modelica.Units.SI.Density rho_w "Density of saturated liquid";
  input Modelica.Units.SI.Density rho_s "Density of saturated vapour";
  input Real x(unit="1") "Mass quality at the riser outlet";
  output Real alfa_v(unit="1") "Mean volumetric void fraction";
  output Real dalfa_dx(unit="1") "Derivative of alfa_v with respect to x";
protected
  Real a = (rho_w - rho_s)*x/rho_s;
  Real L;
algorithm
  if abs(a) < 1e-4 then
    // series for almost zero quality: L/a = 1 - a/2 + a^2/3
    alfa_v := rho_w/(rho_w - rho_s)*(a/2 - a^2/3);
    dalfa_dx := rho_w/rho_s*(1/2 - 2*a/3);
  else
    L := log(1 + a);
    alfa_v := rho_w/(rho_w - rho_s)*(1 - L/a);
    dalfa_dx := rho_w/rho_s*(L/a^2 - 1/(a*(1 + a)));
  end if;
  annotation (Documentation(info="<html>
<p>alfa_v = rho_w/(rho_w - rho_s) [1 - ln(1 + a)/a], with a = (rho_w - rho_s) x / rho_s: mean of the equilibrium void
fraction (no slip) over a riser in which the quality grows linearly from 0 to x (Åström and Bell, 2000).</p>
</html>"));
end meanVoidFraction;
