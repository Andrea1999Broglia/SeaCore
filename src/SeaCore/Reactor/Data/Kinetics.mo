within SeaCore.Reactor.Data;
record Kinetics "Point kinetics parameters"
  extends Modelica.Icons.Record;
  parameter Integer nGruppi(min=1) "Number of precursor groups";
  parameter Real beta(unit="1") "Total delayed-neutron fraction (effective beta)";
  parameter Real a[nGruppi](each unit="1") "Relative group fractions (sum = 1)";
  parameter Modelica.Units.SI.DecayConstant lambda[nGruppi] "Precursor decay constants";
  parameter Modelica.Units.SI.Time Lambda "Prompt neutron generation time";
end Kinetics;
