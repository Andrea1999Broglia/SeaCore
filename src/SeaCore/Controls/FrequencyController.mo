within SeaCore.Controls;
block FrequencyController "Secondary frequency control: integral of the frequency error, common to all TGs"
  import Modelica.Units.SI;
  parameter SI.AngularVelocity w_rif = 376.99 "Reference speed (60 Hz)";
  parameter SI.Time Ti = 30 "Integral time";
  parameter Real k(unit="1") = 20 "Gain on the relative speed error";
  Modelica.Blocks.Interfaces.RealInput w(unit="rad/s") "TG speed (switchboard)";
  Modelica.Blocks.Interfaces.RealOutput correzione(unit="1");
  Real x(start=0, fixed=true) "Integral state";
equation
  der(x) = k*(w_rif - w)/w_rif/Ti;
  correzione = max(-0.5, min(0.5, x));
end FrequencyController;
