within SeaCore.Reactor.Components;
model XenonIodine "I-135 / Xe-135 chain and xenon reactivity"
  import SeaCore.Reactor.Types;

  parameter SeaCore.Reactor.Data.Xenon dati = SeaCore.Reactor.Data.Xenon() "Parameters";
  parameter Types.RelativePower n_start = 1 "Relative power for the initial equilibrium";
  parameter Boolean inizioEquilibrio = true
    "true: I and Xe in equilibrium with n_start; false: clean core (I = Xe = 0)" annotation (Evaluate=true);
  parameter Boolean quasiStatico = false
    "true: I and Xe always in equilibrium with the current power (steady-state maps); false: full dynamics"
    annotation (Evaluate=true);

  Modelica.Blocks.Interfaces.RealInput n(unit="1") "Relative fission power"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealOutput rho_Xe(unit="1") "Xenon reactivity (negative)"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));

  Types.AtomicDensity I "I-135 density";
  Types.AtomicDensity X "Xe-135 density";
  Types.NeutronFlux phi = dati.phi_nom*max(n, 0) "Neutron flux";

initial equation
  if not quasiStatico then
    if inizioEquilibrio then
      der(I) = 0;
      der(X) = 0;
    else
      I = 0;
      X = 0;
    end if;
  end if;

equation
  if quasiStatico then
    0 = dati.gamma_I*dati.Sigma_f*phi - dati.lambda_I*I;
    0 = dati.gamma_X*dati.Sigma_f*phi + dati.lambda_I*I - dati.lambda_X*X - dati.sigma_X*phi*X;
  else
    der(I) = dati.gamma_I*dati.Sigma_f*phi - dati.lambda_I*I;
    der(X) = dati.gamma_X*dati.Sigma_f*phi + dati.lambda_I*I - dati.lambda_X*X - dati.sigma_X*phi*X;
  end if;
  rho_Xe = -dati.sigma_X*X/(dati.nu*dati.Sigma_f);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="I / Xe"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-6}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="I / Xe"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="I-135 / Xe-135", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="dI/dt = γ_I Σ_f φ - λ_I I", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="dX/dt = γ_X Σ_f φ + λ_I I - λ_X X - σ_X φ X", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="ρ_Xe = -σ_X X/(ν Σ_f)", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>Reactivity approximated as -sigma_X*X/(nu*Sigma_f) (xenon absorption relative to
neutron production). At equilibrium at flux phi:
rho_Xe = -(gamma_I + gamma_X)/nu * sigma_X*phi/(lambda_X + sigma_X*phi), independent of Sigma_f.
With the defaults, about -2200 pcm at nominal power.</p>
<p>With <code>quasiStatico=true</code> iodine and xenon stay in equilibrium with the current power (no dynamics over
hours): used for the steady-state maps.</p>
</html>"));
end XenonIodine;
