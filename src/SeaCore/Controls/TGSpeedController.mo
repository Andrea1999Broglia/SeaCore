within SeaCore.Controls;
block TGSpeedController "Speed governor of a TG: droop on the admission valve plus secondary correction"
  import Modelica.Units.SI;
  parameter SI.AngularVelocity w_rif = 376.99 "Reference speed (60 Hz)";
  parameter Real statismo(unit="1") = 0.04 "Droop";
  parameter Real apertura0(unit="1") = 0.6 "Opening with zero error and zero correction";
  parameter Real escursione(unit="1") = 0.8 "Opening change between no load and full load";
  Modelica.Blocks.Interfaces.RealInput w(unit="rad/s") "TG speed";
  Modelica.Blocks.Interfaces.RealInput correzione(unit="1") "Secondary frequency correction (common to the TGs)";
  Modelica.Blocks.Interfaces.RealOutput apertura(unit="1") "Opening of the admission valve";
equation
  apertura = min(1, max(0.02, apertura0 + escursione*(w_rif - w)/(statismo*w_rif) + correzione));
end TGSpeedController;
