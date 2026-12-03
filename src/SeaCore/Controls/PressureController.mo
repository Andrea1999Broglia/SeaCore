within SeaCore.Controls;
block PressureController "Pressurizer pressure: proportional heaters and spray beyond a dead band"
  import Modelica.Units.SI;
  parameter SI.AbsolutePressure p_rif = 15.5e6 "Reference pressure";
  parameter SI.HeatFlowRate Q0 = 50e3 "Heaters with zero error (compensate the losses)";
  parameter SI.HeatFlowRate Q_max = 1.2e6 "Maximum heater power";
  parameter Real k_risc(unit="W/Pa") = 5 "Heaters: +500 kW per 0.1 MPa below the reference";
  parameter SI.PressureDifference banda_spray = 0.1e6 "The spray opens beyond p_rif + band";
  parameter Real k_spray(unit="1/Pa") = 5e-6 "Spray: full opening 0.2 MPa beyond the band";
  Modelica.Blocks.Interfaces.RealInput p(unit="Pa") "Pressurizer pressure";
  Modelica.Blocks.Interfaces.RealOutput Q_riscaldatori(unit="W");
  Modelica.Blocks.Interfaces.RealOutput apertura_spray(unit="1");
equation
  Q_riscaldatori = min(Q_max, max(0, Q0 + k_risc*(p_rif - p)));
  apertura_spray = min(1, max(0, k_spray*(p - p_rif - banda_spray)));
end PressureController;
