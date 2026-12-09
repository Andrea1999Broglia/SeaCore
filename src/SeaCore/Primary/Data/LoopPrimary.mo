within SeaCore.Primary.Data;
record LoopPrimary "Two-loop primary circuit: flows, pressure drops, geometry in the ship frame (assumptions, docs/ASSUMPTIONS.md)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;

  // Nominal point (each loop carries half of the core flow)
  parameter SI.AbsolutePressure p_nom = 15.5e6 "Pressure in the pressurizer dome";
  parameter SI.Temperature T_calda = 583.15 "Hot leg (core outlet, 310 °C)";
  parameter SI.Temperature T_fredda = 553.15 "Cold leg (core inlet, 280 °C)";
  parameter SI.MassFlowRate m_flow_anello = 560 "Nominal flow of one loop";

  // Friction pressure drops at the nominal flow. Sum over loop + vessel = pump head:
  // 30 + 200 + 30 + 30 (loop) + 50 (downcomer) + 60 (core, Reactor.Data.Core) = 400 kPa
  parameter SI.PressureDifference dp_gamba_calda = 30e3 "Hot leg (nozzle - SG)";
  parameter SI.PressureDifference dp_gv = 200e3 "SG U-tubes, primary side (water boxes included)";
  parameter SI.PressureDifference dp_gamba_fredda = 30e3 "Each of the two cold-leg sections (SG - pump, pump - nozzle)";
  parameter SI.PressureDifference dp_downcomer = 50e3 "Downcomer, at the total flow";

  // Pump (one per loop) and motor
  parameter SI.PressureDifference dp_pompa = 400e3 "Nominal head";
  parameter SI.AngularVelocity w_pompa = 188.5 "Nominal speed (1800 rpm: 4 poles at 60 Hz)";
  parameter SI.Inertia J_pompa = 100 "Inertia of pump, motor and flywheel (coast-down T about 10 s; assumption)";
  parameter Real eta_pompa(unit="1") = 0.85 "Pump efficiency";
  parameter Real s_motore(unit="1") = 0.01 "Nominal slip of the induction motor";

  // Flow areas
  parameter SI.Area A_gamba = 0.283 "Hot and cold legs (D = 0.6 m: 2.7 m/s)";
  parameter SI.Area A_gv = 0.1325 "SG tubes (750 tubes of 15 mm inner diameter, SteamGenerator.Data: 5.7 m/s)";
  parameter SI.Length D_h_gv = 0.015 "Inner diameter of an SG tube";
  parameter SI.Area A_downcomer = 1.0 "Annular downcomer";

  // Lumped volumes of the vessel and of the junctions
  parameter SI.Volume V_anello_ingresso = 2 "Inlet annulus of the vessel (collects the cold legs)";
  parameter SI.Volume V_plenum_inf = 4 "Lower plenum";
  parameter SI.Volume V_plenum_sup = 5 "Upper plenum";
  parameter SI.Volume V_giunzione = 0.3 "Junction on the hot leg (surge line branch)";

  // Layout in the ship frame for loop 1 (port side, y > 0); loop 2 is symmetric (y -> -y).
  // Vessel on the z axis; core between z = -4 and -2.8 (Reactor.Data.Core); SG higher up for natural circulation.
  parameter SI.Position z_ugelli = -1.5 "Elevation of the vessel nozzles and of the inlet annulus";
  parameter SI.Position y_ugelli = 1.0 "Distance of the nozzles from the vessel axis";
  parameter SI.Position r_plenum_sup[3] = {0, 0, -2.0} "Centre of the upper plenum";
  parameter SI.Position r_plenum_inf[3] = {0, 0, -4.5} "Centre of the lower plenum";
  parameter SI.Position r_downcomer_basso[3] = {0, 0, -4.5}
    "Bottom of the downcomer: symmetric annulus, represented on the axis (off-axis it would create a fictitious area for the roll forces)";
  parameter SI.Position y_gv = 3.5 "SG axis";
  parameter SI.Position z_piastra_gv = 0 "SG tube sheet (inlet and outlet of the tubes)";
  parameter SI.Position z_curva_gv = 6 "Top of the U-bends";
  parameter SI.Length L_ramo_gv = 7 "Length of each leg of the U-tubes (bend included)";
  parameter SI.Position r_giunzione[3] = {0, 2.5, -1.0} "Junction of the surge line on the hot leg";
  parameter SI.Position r_pompa[3] = {0, 2.5, -2.0} "Pump (suction and discharge)";
  parameter Integer nNodi_gv = 5 "Nodes for each leg of the U-tubes";

  // Ideal steam generator (heat sink, for the tests of the primary without the SG model)
  parameter SI.Temperature T_secondario = 543.15 "Saturation on the secondary side (5.5 MPa: 270 °C)";
  parameter SI.ThermalConductance UA_gv = 4.47e6
    "Global conductance of one SG: 90 MW between 310 and 280 °C against 270 °C (4.16e6 with continuous LMTD = 21.6 K; +7 % for the 10 mixed nodes, tuned on the simulated steady state)";

  // Pressurizer and surge line
  parameter SI.Volume V_prz = 8 "Pressurizer volume";
  parameter SI.Area A_prz = 2 "Pressurizer cross section (height 4 m)";
  parameter SI.Position r_prz_fondo[3] = {2, 1.5, 1.0} "Bottom of the pressurizer";
  parameter SI.Length livello_prz = 2 "Nominal level (50 %)";
  parameter SI.HeatFlowRate Q_perdite_prz = 50e3 "Heat losses of the pressurizer";
  parameter SI.Area A_surge = 0.0314 "Surge line (D = 0.2 m)";
  parameter SI.Length L_surge = 6 "Length of the surge line";
  parameter SI.PressureDifference dp_surge = 20e3 "Loss of the surge line at 20 kg/s";
  parameter SI.MassFlowRate m_flow_surge = 20 "Reference flow of the surge line";
  parameter Real Kv_spray = 30 "Spray valve (from the pump discharge): about 10 kg/s with 0.25 MPa at full opening";
end LoopPrimary;
