within SeaCore.SteamGenerator.Data;
record UTubeSteamGenerator "U-tube SG of 90 MW (one per loop): tubes, wall, secondary side (assumptions, docs/ASSUMPTIONS.md)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;

  // Nominal point
  parameter SI.Power Q_nom = 90e6 "Nominal power (half of the reactor)";
  parameter SI.AbsolutePressure p_nom = 5.5e6 "Steam pressure";
  parameter SI.MassFlowRate m_vapore_nom = 42 "Steam flow (feedwater at 140 °C)";
  parameter SI.Temperature T_alimento = 413.15 "Feedwater temperature";

  // U-tubes (primary side in Primary.Data.LoopPrimary: A_gv = N_tubi*pi*D_i^2/4)
  parameter Integer N_tubi = 750 "Number of U-tubes";
  parameter SI.Length D_i = 0.015 "Inner diameter";
  parameter SI.Length s_tubo = 1e-3 "Wall thickness";
  parameter SI.Length L_tubo = 14 "Length of a tube (two legs of 7 m, bend included)";
  parameter SI.ThermalConductivity lambda_tubo = 16 "Conductivity of Inconel 690";
  parameter SI.Density rho_tubo = 8190 "Density of Inconel 690";
  parameter SI.SpecificHeatCapacity c_tubo = 450 "Specific heat of Inconel 690";
  final parameter SI.Area A_parete = N_tubi*Modelica.Constants.pi*(D_i + s_tubo)*L_tubo
    "Mean area of the tube wall";
  final parameter SI.Area A_esterna = N_tubi*Modelica.Constants.pi*(D_i + 2*s_tubo)*L_tubo
    "Outer area of the tubes (boiling side)";

  // Secondary side (Åström-Bell): volumes and geometry
  parameter SI.Volume V_riser = 4 "Riser volume (tube bundle, tubes excluded)";
  parameter SI.Volume V_downcomer = 2 "Volume of the annular downcomer";
  parameter SI.Area A_downcomer = 0.25 "Downcomer cross section";
  parameter SI.Volume V_duomo = 10 "Dome volume (separators and dryers)";
  parameter SI.Area A_duomo = 3 "Dome cross section at the normal level";
  parameter SI.Length livello_nom = 1.5 "Nominal level in the dome (water + bubbles below the free surface)";
  parameter Real k_circolazione(unit="1") = 292
    "Friction coefficient of the recirculation: circulation ratio 4 at nominal power (assumption)";
  parameter SI.Volume V_sd0 = 7.7
    "Åström-Bell parameter: at steady state V_sd = V_sd0 - T_d q_cd/rho_s, with q_cd = (h_w - h_f)/h_c q_f = 15.6 kg/s of steam condensed by the feedwater; 7.7 m3 gives about 1 m3 of bubbles below the free surface";
  parameter SI.MassFlowRate q_vapore_riser_nom = 56.5
    "Steam produced in the riser at nominal power (x q_dc = 0.33 x 171 kg/s): V_sd0 refers to this value";
  parameter SI.Time T_d = 12 "Residence time of the steam in the dome (Åström-Bell)";
  parameter Real beta(unit="1") = 0.3 "Coefficient of the steam flow through the free surface (Åström-Bell)";
  parameter SI.HeatCapacity C_metallo = 2e7 "Heat capacity of the shell (about 40 t of steel), at saturation";
end UTubeSteamGenerator;
