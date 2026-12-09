within SeaCore.Reactor.Data;
record Core "Thermal and hydraulic data of the core (generic marine PWR, assumptions from open literature)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;

  parameter SI.Power P_nom = 180e6 "Nominal thermal power (design point, docs/ASSUMPTIONS.md)";

  parameter Real f_moderatore(unit="1") = 0.026
    "Fraction of the power deposited directly in the coolant (neutron slowing-down and gamma; 2-3% in PWRs)";

  // Fuel (lumped thermal model: fuel + gap + cladding)
  parameter SI.TemperatureDifference dT_comb_nom = 350
    "Mean fuel - coolant temperature difference with all the nominal power in the fuel (assumption, typical PWR; with f_moderatore it becomes (1 - f_moderatore)*dT_comb_nom)";
  parameter SI.Time tau_comb = 5 "Thermal time constant of the fuel (typical PWR 4..7 s)";
  parameter SI.ThermalConductance UA_comb = P_nom/dT_comb_nom "Fuel-coolant conductance";
  parameter SI.HeatCapacity C_comb = tau_comb*UA_comb "Heat capacity of the fuel";

  // Coolant (primary circuit)
  parameter SI.AbsolutePressure p_nom = 15.5e6 "Primary pressure";
  parameter SI.Temperature T_ingresso_nom = 553.15 "Core inlet temperature (280 °C)";
  parameter SI.Temperature T_uscita_nom = 583.15 "Core outlet temperature (310 °C)";
  parameter SI.MassFlowRate m_flow_nom = 1120
    "Total nominal flow, 2 loops (P_nom/(h(T_outlet) - h(T_inlet)) at p_nom with IF97 = 1118 kg/s)";

  // Geometry of the equivalent channel (ship frame, origin at the centre of rotation)
  parameter SI.Position r_ingresso[3] = {0, 0, -4} "Coolant inlet (bottom of the core)";
  parameter SI.Position r_uscita[3] = {0, 0, -2.8} "Coolant outlet (top of the core, active height 1.2 m)";
  parameter SI.Length H_attiva = 1.2 "Active height (consistent with r_ingresso and r_uscita)";
  parameter SI.Length delta_estrapolazione = 0.1
    "Axial extrapolation distance of the flux (water reflector; assumption, gives an axial peaking of 1.38)";
  parameter SI.Area A_passaggio = 1.0 "Coolant flow area (velocity ~1.5 m/s at nominal flow)";
  parameter SI.PressureDifference dp_nom = 6e4 "Core pressure drop at nominal flow";
end Core;
