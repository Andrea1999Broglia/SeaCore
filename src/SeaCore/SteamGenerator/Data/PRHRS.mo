within SeaCore.SteamGenerator.Data;
record PRHRS
  "Passive residual heat removal system (PRHRS) of a once-through SG module, as in SMART (docs/REFERENCES.md REF-30…REF-32)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;

  // Capacity and actuation
  parameter SI.Power Q_nom = 0.02*180e6
    "Capacity of one train (one per SG module): 2 % of the nominal power, 4 % in all as the 4 trains of 1 % of SMART (REF-32, status A: assumption A-SG-09)";
  parameter SI.Time t_ritardo = 5
    "Delay between signal (scram) and opening of the PRHRS valves with closure of main steam and feedwater (SMART-ITL, REF-31)";
  parameter SI.Time T_valvole = 2 "Stroke time constant of the valves";

  // Elevations in the ship frame (assumption A-SG-09: tank above the vessel, as the ECT of SMART; SMART elevations not found)
  parameter SI.Position z_hx_alto = 18 "Steam inlet into the heat exchanger (10 m above the SG outlet)";
  parameter SI.Position z_hx_basso = 14 "Condensate outlet from the heat exchanger";

  // Condensing heat exchanger immersed in the tank (ECT)
  parameter Integer N_tubi = 40 "Vertical tubes of the heat exchanger";
  parameter SI.Length D_i = 0.021 "Inner diameter of the tubes";
  parameter SI.Length L_tubi = 4 "Length of the tubes (z_hx_alto - z_hx_basso)";
  parameter SI.CoefficientOfHeatTransfer alpha_interno = 1e4 "Tube-side coefficient (film condensation), constant";
  parameter SI.CoefficientOfHeatTransfer alpha_esterno = 2000
    "Wall-tank coefficient (natural convection and subcooled boiling), wall included: U about 1.7 kW/m2K";
  final parameter SI.Area A_scambio = N_tubi*Modelica.Constants.pi*D_i*L_tubi "Heat transfer area (about 10.6 m2)";

  // Tank (ECT): heat capacity only, without boiling (A-SG-09)
  parameter SI.Volume V_vasca = 100 "Tank water per train";
  parameter SI.Temperature T_vasca = 313.15 "Initial tank temperature (40 °C)";

  // Lines
  parameter SI.Length D_vapore = 0.1 "Diameter of the steam line (SG -> heat exchanger)";
  parameter SI.Length D_ritorno = 0.05 "Diameter of the condensate return line (heat exchanger -> SG inlet)";
  parameter SI.MassFlowRate m_flow_nom = 1.5
    "Design flow: Q_nom / (h of saturated steam at 5 MPa - h of water at 60 °C) = 3.6 MW / 2.5 MJ/kg";
  parameter SI.PressureDifference dp_nom = 1e4 "Pressure drops of the whole circuit at the design flow (small)";
  annotation (Documentation(info="<html>
<p>One PRHRS train per SG module. In SMART (REF-30, REF-31) the PRHRS has 4 trains, each with a condensing heat
exchanger immersed in a water tank (ECT) above the vessel, a make-up tank and valves: on scram the PRHRS valves
open and those of main steam and feedwater close, and the secondary side of the SGs
becomes a closed circuit in two-phase natural circulation (steam from the SG to the heat exchanger, condensate back
to the SG inlet). Here: no make-up tank and a tank without boiling (A-SG-09).</p>
</html>"));
end PRHRS;
