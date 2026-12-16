within SeaCore.Reactor.Components;
model PointKinetics "Point kinetics with nGruppi precursor groups (normalised variables)"
  import SeaCore.Reactor.Types;

  parameter SeaCore.Reactor.Data.Kinetics dati = SeaCore.Reactor.Data.U235_6groups()
    "Kinetics parameters" annotation (choicesAllMatching=true);
  parameter Types.RelativePower n_start = 1 "Initial relative power";
  parameter Boolean inizioStazionario = true
    "true: precursors in equilibrium with n_start (requires rho = 0 at the start)" annotation (Evaluate=true);
  parameter Types.RelativePower n_min = 1e-12 "Lower bound (avoids numerical negative values)";
  parameter Real S(unit="1/s") = 0
    "Normalised neutron source (start-up source and photoneutrons): with a subcritical reactor n tends to
    S*Lambda/(-rho) instead of zero; 0 = no source";

  Modelica.Blocks.Interfaces.RealInput rho(unit="1") "Total reactivity"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealOutput n(unit="1") "Relative fission power"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));

  Real c[dati.nGruppi](each unit="1", each start=n_start)
    "Normalised precursors: c_i = C_i*Lambda*lambda_i/beta_i (at equilibrium c_i = n)";
  Real periodoInverso(unit="1/s") = der(n)/max(n, n_min) "Inverse period, 1/T";

protected
  final parameter Real beta_i[dati.nGruppi] = dati.beta*dati.a "Group fractions";

initial equation
  n = n_start;
  if inizioStazionario then
    c = fill(n_start, dati.nGruppi);
  end if;

equation
  der(n) = (rho - dati.beta)/dati.Lambda*n + sum(beta_i[i]/dati.Lambda*c[i] for i in 1:dati.nGruppi) + S;
  for i in 1:dati.nGruppi loop
    der(c[i]) = dati.lambda[i]*(n - c[i]);
  end for;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Kinetics"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,16}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Kinetics"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Point kinetics, G precursor groups", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="dn/dt = (ρ - β)/Λ n + Σ β_i/Λ c_i + S", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="dc_i/dt = λ_i (n - c_i)", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<pre>  dn/dt  = (rho - beta)/Lambda*n + sum(beta_i/Lambda*c_i) + S
  dc_i/dt = lambda_i*(n - c_i)</pre>
<p>The normalisation of the precursors (c_i = n at equilibrium) gives states all of order 1.
With <code>inizioStazionario=true</code> the reactor is critical at the start: the input rho must be 0
at t = 0, otherwise the initial condition is not an equilibrium. With the source S &gt; 0 the critical equilibrium
requires rho = -S Lambda/n (with S = 1.65e-3 1/s and n = 1: -3.3e-8, negligible); with the reactor shut down n stays at
S Lambda/(-rho) instead of decaying without limit (A-NEU-09, L-03).</p>
</html>"));
end PointKinetics;
