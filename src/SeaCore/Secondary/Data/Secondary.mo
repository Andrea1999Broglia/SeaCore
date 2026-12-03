within SeaCore.Secondary.Data;
record Secondary "Steam cycle of one turbogenerator (half of the plant): turbines, separator, regenerative heating, condenser"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;

  // Steam from the SGs (each TG receives the production of one SG)
  parameter SI.MassFlowRate m_vapore = 42 "Steam flow of one TG";
  parameter SI.AbsolutePressure p_vapore = 5.47e6 "Steam pressure at the SGs (PrimarioConGV)";
  parameter SI.TemperatureDifference surriscaldamento = 0
    "Steam superheat at the SGs used for the design point of the cycle (0: saturated steam, two-loop reference; iPWR: 25 K design value, SecondarioIPWR)";
  parameter SI.AbsolutePressure p_ammissione = 5.3e6 "Pressure in the steam chest (downstream of the valve)";

  // Intermediate pressures
  parameter SI.AbsolutePressure p_separatore = 0.5e6 "HP exhaust, moisture separator and extraction to the feedwater heater";
  parameter SI.AbsolutePressure p_spillamento = 0.2e6 "LP extraction to the deaerator";
  parameter SI.AbsolutePressure p_condensatore = 7e3 "Condenser";

  // Nominal flows of the sections (balances of the design point, docs/ASSUMPTIONS.md)
  parameter SI.MassFlowRate m_AP = 42 "HP section";
  parameter SI.MassFlowRate m_BP1 = 34.2 "First LP section (after separator and extraction to the feedwater heater)";
  parameter SI.MassFlowRate m_BP2 = 29.9 "Second LP section (after the extraction to the deaerator)";
  parameter Real eta_turbina(unit="1") = 0.87 "Dry isentropic efficiency";

  // Volumes
  parameter SI.Volume V_cassa = 2 "Steam chest";
  parameter SI.Volume V_separatore = 6 "Moisture separator";
  parameter SI.Area A_separatore = 2 "Separator cross section";
  parameter SI.Volume V_spillamento = 8 "LP crossover with the extraction";
  parameter SI.Volume V_degasatore = 30 "Deaerator (feedwater tank)";
  parameter SI.Area A_degasatore = 12 "Deaerator cross section";
  parameter SI.Length livello_degasatore = 1.2 "Nominal deaerator level";
  parameter SI.Volume V_condensatore = 60 "Condenser (shell and hotwell)";
  parameter SI.Area A_condensatore = 12 "Hotwell cross section";
  parameter SI.Length livello_condensatore = 0.6 "Nominal hotwell level";
  parameter SI.Volume V_preriscaldatore = 3 "Feedwater-heater shell";
  parameter SI.Area A_preriscaldatore = 1.5 "Cross section of the feedwater-heater shell";

  // Valves (Kv)
  parameter Real Kv_ammissione = 785 "Admission valve: 42 kg/s with about 0.17 MPa at 90 % opening";
  parameter Real Kv_preriscaldatore = 300 "Extraction to the feedwater heater (orifice)";
  parameter Real Kv_degasatore = 1100 "Extraction to the deaerator (orifice)";
  parameter Real Kv_condensa = 150 "Condensate valve (deaerator level)";
  parameter Real Kv_alimento = 100 "Feedwater valve (steam flow)";
  parameter Real Kv_bypass = 105 "Bypass to the condenser: about 17 kg/s (40 %) at critical flow from 5.5 MPa";

  // Pumps
  parameter SI.PressureDifference dp_pompa_condensa = 0.5e6 "Extraction pump";
  parameter SI.PressureDifference dp_pompa_alimento = 6.2e6 "Feed pump";

  // Surface feedwater heater (tubes on the feedwater side)
  parameter SI.Area A_tubi_preriscaldatore = 0.02 "Flow area of the tubes";
  parameter SI.Length L_tubi_preriscaldatore = 10 "Length of the tubes";
  parameter SI.Length D_tubi_preriscaldatore = 0.015 "Inner diameter of the tubes";
  parameter SI.CoefficientOfHeatTransfer alpha_preriscaldatore = 5000 "Overall coefficient (water side dominant)";

  // Condenser
  parameter SI.ThermalConductance UA_condensatore = 6.6e6 "Condenser conductance: 7 kPa with the sea at 25 °C";
  parameter SI.MassFlowRate m_mare = 1950 "Sea-water flow";
  parameter SI.Temperature T_mare = 298.15 "Sea temperature";
end Secondary;
