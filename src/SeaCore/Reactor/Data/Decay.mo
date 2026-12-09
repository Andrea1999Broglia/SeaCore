within SeaCore.Reactor.Data;
record Decay "Decay-heat groups of the fission products"
  extends Modelica.Icons.Record;
  parameter Integer nGruppi(min=1) "Number of groups";
  parameter Real E[nGruppi](each unit="1")
    "Fractions of the fission power (equilibrium after infinite irradiation)";
  parameter Modelica.Units.SI.DecayConstant lambda[nGruppi] "Decay constants";
end Decay;
