within SeaCore.Reactor.Components;
model Feedbacks "Doppler and moderator feedback reactivity (linear)"
  parameter SeaCore.Reactor.Data.Feedbacks dati = SeaCore.Reactor.Data.Feedbacks() "Coefficients";

  Modelica.Blocks.Interfaces.RealInput Tf(unit="K") "Mean fuel temperature";
  Modelica.Blocks.Interfaces.RealInput Tm(unit="K") "Mean moderator temperature";
  Modelica.Blocks.Interfaces.RealOutput rho(unit="1") "Feedback reactivity";

  Real rho_D(unit="1") = if dati.dopplerRadice then 2*dati.alpha_D*sqrt(dati.Tf_rif)*(sqrt(max(Tf, 1)) - sqrt(dati.Tf_rif))
    else dati.alpha_D*(Tf - dati.Tf_rif) "Doppler contribution";
  Real rho_M(unit="1") = dati.alpha_M*(Tm - dati.Tm_rif) "Moderator contribution";

equation
  rho = rho_D + rho_M;

  annotation (Documentation(info="<html>
<p>Moderator: rho_M = alpha_M (Tm - Tm_rif). Linear Doppler: rho_D = alpha_D (Tf - Tf_rif); with
<code>dati.dopplerRadice</code>: rho_D = 2 alpha_D sqrt(Tf_rif) (sqrt(Tf) - sqrt(Tf_rif)), which has slope alpha_D at Tf_rif
and a coefficient decreasing as 1/sqrt(Tf) at high temperatures.</p>
</html>"));
end Feedbacks;
