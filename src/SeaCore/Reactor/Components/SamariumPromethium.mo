within SeaCore.Reactor.Components;
model SamariumPromethium "Pm-149 / Sm-149 chain and samarium reactivity"
  import SeaCore.Reactor.Types;

  parameter SeaCore.Reactor.Data.Samarium dati = SeaCore.Reactor.Data.Samarium() "Parameters";
  parameter SeaCore.Reactor.Data.Xenon dxe = SeaCore.Reactor.Data.Xenon()
    "Common core data (nu, Sigma_f, phi_nom)";
  parameter Types.RelativePower n_start = 1 "Relative power for the initial equilibrium (> 0)";
  parameter Boolean inizioEquilibrio = true
    "true: Pm and Sm in equilibrium with n_start; false: clean core (Pm = Sm = 0)" annotation (Evaluate=true);

  Modelica.Blocks.Interfaces.RealInput n(unit="1") "Relative fission power"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealOutput rho_Sm(unit="1") "Samarium reactivity (negative)"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));

  Types.AtomicDensity Pm(nominal=1e21) "Pm-149 density";
  Types.AtomicDensity Sm(nominal=1e22) "Sm-149 density";
  Types.NeutronFlux phi = dxe.phi_nom*max(n, 0) "Neutron flux";

initial equation
  if inizioEquilibrio then
    der(Pm) = 0;
    der(Sm) = 0;
  else
    Pm = 0;
    Sm = 0;
  end if;

equation
  der(Pm) = dati.gamma_Pm*dxe.Sigma_f*phi - dati.lambda_Pm*Pm;
  der(Sm) = dati.lambda_Pm*Pm - dati.sigma_Sm*phi*Sm;
  rho_Sm = -dati.sigma_Sm*Sm/(dxe.nu*dxe.Sigma_f);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Pm / Sm"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Sm-149 is stable and disappears only by absorption. At equilibrium at flux phi &gt; 0:
Sm = gamma_Pm Sigma_f/sigma_Sm and rho_Sm = -gamma_Pm/nu (about -465 pcm), independent of the flux.
After shutdown all the Pm-149 decays into Sm-149: the reactivity falls to
-gamma_Pm/nu (1 + sigma_Sm phi/lambda_Pm), without recovery.</p>
<p>With <code>inizioEquilibrio=true</code> n_start &gt; 0 is needed.</p>
</html>"));
end SamariumPromethium;
