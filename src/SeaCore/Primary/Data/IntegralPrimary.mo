within SeaCore.Primary.Data;
record IntegralPrimary
  "Integral primary (iPWR): flows, pressure drops, canned-motor pumps, geometry in the ship frame (assumptions, docs/ASSUMPTIONS.md)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;

  // Nominal point: equal to the two-loop reference (decision of 2026-09-28)
  parameter SI.AbsolutePressure p_nom = 15.5e6 "Pressure in the head (pressurizer dome)";
  parameter SI.Temperature T_calda = 583.15 "Core outlet (310 °C)";
  parameter SI.Temperature T_fredda = 553.15 "Core inlet (280 °C)";
  parameter SI.MassFlowRate m_flow_nom = 1120 "Nominal core flow";
  parameter Integer nPompe = 4 "Canned-motor pumps in parallel, half for each SG sector (SMART: 4)";
  final parameter SI.MassFlowRate m_flow_settore = m_flow_nom/2 "Nominal flow of a sector (one SG module)";
  final parameter SI.MassFlowRate m_flow_pompa = m_flow_nom/nPompe "Nominal flow of one pump";

  // Friction pressure drops at the nominal flow. Sum along the path = pump head:
  // 60 (core, Reactor.Data.Core) + 10 (chimney) + 50 (SG bundle) + 10 (suction) + 20 (downcomer) = 150 kPa,
  // against 400 kPa in the reference: no legs and no U-tubes
  parameter SI.PressureDifference dp_camino = 10e3 "Chimney (riser), at the total flow";
  parameter SI.PressureDifference dp_aspirazione = 10e3 "Bundle outlet - pump suction, at the sector flow";
  parameter SI.PressureDifference dp_downcomer = 20e3 "Downcomer, at the total flow";

  // Canned-motor pumps (assumption: order of magnitude of SMART and RITM-200)
  parameter SI.PressureDifference dp_pompa = 150e3 "Nominal head";
  parameter SI.AngularVelocity w_pompa = 376.99 "Nominal speed (3600 rpm: 2 poles at 60 Hz)";
  parameter SI.Inertia J_pompa = 1.5
    "Inertia of impeller and canned rotor, without flywheel (coast-down T about 3 s: canned-motor pumps have little inertia; assumption)";
  parameter Real eta_pompa(unit="1") = 0.75 "Pump efficiency (canned motor: losses in the wetted air gap)";
  parameter Real s_motore(unit="1") = 0.02 "Nominal slip of the induction motor";

  // Flow areas
  parameter SI.Area A_camino = 2.0 "Chimney (D about 1.6 m: 0.8 m/s)";
  parameter SI.Area A_downcomer = 1.0 "Annular downcomer below the SGs";
  parameter SI.Area A_aspirazione = 0.5 "Connection between the bottom of the bundle and the suction of the pumps of a sector";

  // Lumped volumes
  parameter SI.Volume V_plenum_inf = 4 "Lower plenum";
  parameter SI.Volume V_plenum_sup = 6 "Upper plenum (top of the chimney, flow reversal towards the SGs)";
  parameter SI.Volume V_aspirazione = 1 "Suction header of the pumps of a sector";
  parameter SI.Volume V_mandata = 2 "Discharge header of the pumps (top of the downcomer)";

  // Layout in the ship frame. Vessel on the z axis; core between z = -4 and -2.8 (Reactor.Data.Core); the two SG
  // sectors (one per module) in the annulus around the chimney, at y = +-y_gv, so that roll acts on them in
  // antiphase; downcomer and plena represented on the axis (symmetric annulus, as in the reference)
  parameter SI.Position z_camino = 8.5 "Top of the chimney and centre of the upper plenum";
  parameter SI.Position z_gv_alto = 8.0 "Primary inlet into the SG bundle (top of the bundle)";
  parameter SI.Position z_gv_basso = 0.0 "Primary outlet from the bundle (bottom): bundle height 8 m (Dati.GeneratoreVaporeElicoidale.H)";
  parameter SI.Position y_gv = 1.2 "Distance of the SG sectors from the vessel axis";
  parameter SI.Position z_pompe = -0.6 "Elevation of the pumps (suction and discharge) and of the top of the downcomer";
  parameter SI.Position r_plenum_inf[3] = {0, 0, -4.5} "Centre of the lower plenum and bottom of the downcomer";
  parameter Integer nNodi_gv = 20 "Nodes of the primary side of a sector (equal to the nodes of the SG module)";

  // Pressurizer in the head (assumption: head of about 3 m diameter; as in IRIS and SMART it is larger than that of a
  // loop PWR, here 14 m3 against 8) and perforated plate instead of the surge line
  parameter SI.Volume V_prz = 14 "Pressurizer volume";
  parameter SI.Area A_prz = 7 "Pressurizer cross section (height 2 m)";
  parameter SI.Position r_prz_fondo[3] = {0, 0, 9.3} "Bottom of the pressurizer (perforated plate) on the vessel axis";
  parameter SI.Length livello_prz = 1 "Nominal level (50 %)";
  parameter SI.HeatFlowRate Q_perdite_prz = 50e3 "Heat losses of the pressurizer";
  parameter SI.Area A_piastra = 0.5
    "Area of the plate holes (with 0.05 m2 the volume of the plate, 0.04 m3, heated above saturation at almost zero
    flow: enthalpy blend below m_flow_small, TERMOIDRAULICA.md §6)";
  parameter SI.PressureDifference dp_piastra = 5e3 "Loss of the plate at m_flow_surge";
  parameter SI.MassFlowRate m_flow_surge = 20 "Reference flow of the plate";
  parameter Real Kv_spray = 37 "Spray valve (from the pump discharge): about 10 kg/s with 0.15 MPa at full opening";

  // Ideal steam generator (sink at imposed temperature, for the tests of the primary)
  parameter SI.Temperature T_secondario = 543.15 "Temperature of the ideal sink (saturation at 5.5 MPa: 270 °C)";
  final parameter SI.ThermalConductance UA_gv = 90e6/(T_calda - T_fredda)*nNodi_gv*(((T_calda - T_secondario)/(T_fredda - T_secondario))^(1/nNodi_gv) - 1)
    "Conductance of a sector: exact for nNodi_gv mixed volumes in series, 90 MW between 310 and 280 °C against T_secondario";
end IntegralPrimary;
