within SeaCore.Reactor.Components;
model Feedbacks "Doppler and moderator feedback reactivity (linear)"
  parameter SeaCore.Reactor.Data.Feedbacks dati = SeaCore.Reactor.Data.Feedbacks() "Coefficients";

  Modelica.Blocks.Interfaces.RealInput Tf(unit="K") "Mean fuel temperature"
    annotation (Placement(transformation(extent={{-120,40},{-100,60}})));
  Modelica.Blocks.Interfaces.RealInput Tm(unit="K") "Mean moderator temperature"
    annotation (Placement(transformation(extent={{-120,-60},{-100,-40}})));
  Modelica.Blocks.Interfaces.RealOutput rho(unit="1") "Feedback reactivity"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));

  Real rho_D(unit="1") = if dati.dopplerRadice then 2*dati.alpha_D*sqrt(dati.Tf_rif)*(sqrt(max(Tf, 1)) - sqrt(dati.Tf_rif))
    else dati.alpha_D*(Tf - dati.Tf_rif) "Doppler contribution";
  Real rho_M(unit="1") = dati.alpha_M*(Tm - dati.Tm_rif) "Moderator contribution";

equation
  rho = rho_D + rho_M;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Feedback"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Moderator: rho_M = alpha_M (Tm - Tm_rif). Linear Doppler: rho_D = alpha_D (Tf - Tf_rif); with
<code>dati.dopplerRadice</code>: rho_D = 2 alpha_D sqrt(Tf_rif) (sqrt(Tf) - sqrt(Tf_rif)), which has slope alpha_D at Tf_rif
and a coefficient decreasing as 1/sqrt(Tf) at high temperatures.</p>
</html>"));
end Feedbacks;
