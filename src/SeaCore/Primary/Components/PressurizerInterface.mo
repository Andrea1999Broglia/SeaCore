within SeaCore.Primary.Components;
partial model PressurizerInterface
  "Common interface of the pressurizers (two regions with IF97 and two linearised regions): parameters, ports, summary quantities"
  import Modelica.Units.SI;
  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Two-phase medium" annotation (choicesAllMatching=true);
  outer SeaCore.Environment.ShipMotion nave;
  parameter SI.Volume V = 8 "Internal volume";
  parameter SI.Area A = 2 "Horizontal cross section";
  parameter SI.Position r_fondo[3] = {0, 0, 0} "Position of the bottom (surge port) in the ship frame";
  parameter SI.Time tau_ev = 1 "Time constant of evaporation (flashing)";
  parameter SI.Time tau_cond = 1 "Time constant of condensation (rainout)";
  parameter SI.Time tau_sh = 5 "Time constant of the vapour superheat towards the liquid";
  parameter SI.HeatFlowRate Q_perdite = 0 "Heat losses to the environment (from the vapour region)";
  parameter SI.MassFlowRate m_flow_small = 0.02 "Regularisation of surge and spray";
  parameter Medium.AbsolutePressure p_start = 15.5e6 "Initial pressure";
  parameter SI.Length livello_start = V/A/2 "Initial liquid level";
  Modelica.Fluid.Interfaces.FluidPort_a port_surge(redeclare package Medium = Medium) "Surge (bottom)";
  Modelica.Fluid.Interfaces.FluidPort_a port_spray(redeclare package Medium = Medium) "Spray (top)";
  Modelica.Blocks.Interfaces.RealInput Q_riscaldatori(unit="W") "Heater power";
  SI.AbsolutePressure p "Pressure";
  SI.Volume V_l "Liquid volume";
  SI.Length livello "Liquid level from the bottom";
  SI.Mass M_tot "Total mass";
  SI.Energy U_tot "Total internal energy";
  SI.MassFlowRate w_surge "Surge flow (positive inflowing)";
  SI.MassFlowRate w_spray "Spray flow";
end PressurizerInterface;
