within SeaCore.Reactor.Components;
model DecayHeat "Total thermal power = prompt part of fission + decay heat"
  import SeaCore.Reactor.Types;

  parameter SeaCore.Reactor.Data.Decay dati = SeaCore.Reactor.Data.ANS73_11groups()
    "Decay-heat groups" annotation (choicesAllMatching=true);
  parameter Types.RelativePower n_start = 1
    "Historical relative fission power: groups initialised at equilibrium (infinite irradiation)";

  Modelica.Blocks.Interfaces.RealInput n(unit="1") "Relative fission power"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.RealOutput q(unit="1")
    "Total relative thermal power (= n at steady state)"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));

  Real H[dati.nGruppi](each unit="1") "Relative decay power per group";
  Real q_decadimento(unit="1") = sum(H) "Relative decay power";

protected
  final parameter Real E_tot = sum(dati.E) "Total decay fraction at equilibrium";

initial equation
  H = dati.E*n_start;

equation
  for j in 1:dati.nGruppi loop
    der(H[j]) = dati.lambda[j]*(dati.E[j]*n - H[j]);
  end for;
  q = (1 - E_tot)*n + q_decadimento;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Decay heat"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Each group j accumulates the fraction E_j of the fission power and decays with lambda_j.
The part (1 - sum(E)) is deposited instantaneously, so that at steady state q = n.
After a shutdown from steady state: q(t) = sum(E_j*exp(-lambda_j*t)).</p>
</html>"));
end DecayHeat;
