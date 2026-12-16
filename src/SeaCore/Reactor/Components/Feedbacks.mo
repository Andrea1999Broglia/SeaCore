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
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-6}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Feedback"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Doppler and moderator", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="ρ_M = α_M (T_m - T_m,ref)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="ρ_D = α_D (T_f - T_f,ref)     (or in √T_f)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="ρ = ρ_D + ρ_M", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Moderator: rho_M = alpha_M (Tm - Tm_rif). Linear Doppler: rho_D = alpha_D (Tf - Tf_rif); with
<code>dati.dopplerRadice</code>: rho_D = 2 alpha_D sqrt(Tf_rif) (sqrt(Tf) - sqrt(Tf_rif)), which has slope alpha_D at Tf_rif
and a coefficient decreasing as 1/sqrt(Tf) at high temperatures.</p>
</html>"));
end Feedbacks;
