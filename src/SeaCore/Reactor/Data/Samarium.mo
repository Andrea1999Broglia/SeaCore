within SeaCore.Reactor.Data;
record Samarium "Parameters of the Pm-149 / Sm-149 chain"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;
  parameter Real gamma_Pm(unit="1") = 0.0113 "Cumulative fission yield of the mass-149 chain (thermal U-235)";
  parameter SI.DecayConstant lambda_Pm = Modelica.Math.log(2)/(53.1*3600) "Pm-149, half-life 53.1 h";
  parameter SeaCore.Reactor.Types.MicroscopicCrossSection sigma_Sm = 4.08e-24
    "Sm-149 absorption in a thermal spectrum (40 800 barn); Sm-149 is stable";
end Samarium;
