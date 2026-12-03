within SeaCore.Reactor.Data;
record Xenon "Parameters of the I-135 / Xe-135 chain"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;
  parameter Real gamma_I(unit="1") = 0.0639 "Cumulative fission yield of I-135 (thermal U-235)";
  parameter Real gamma_X(unit="1") = 0.00237 "Direct fission yield of Xe-135 (thermal U-235)";
  parameter SI.DecayConstant lambda_I = Modelica.Math.log(2)/(6.57*3600) "I-135, half-life 6.57 h";
  parameter SI.DecayConstant lambda_X = Modelica.Math.log(2)/(9.14*3600) "Xe-135, half-life 9.14 h";
  parameter SeaCore.Reactor.Types.MicroscopicCrossSection sigma_X = 2.65e-22
    "Xe-135 absorption in a thermal spectrum (2.65e6 barn)";
  parameter Real nu(unit="1") = 2.43 "Neutrons per fission (thermal U-235)";
  parameter Real Sigma_f(unit="1/m") = 5
    "Macroscopic fission cross section of the homogenised core (assumption; does not affect the equilibrium worth)";
  parameter SeaCore.Reactor.Types.NeutronFlux phi_nom = 3e17
    "Mean thermal flux at nominal power (assumption: 3e13 n/cm2/s)";
end Xenon;
