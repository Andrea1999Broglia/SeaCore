within SeaCore.SteamGenerator.Data;
record HelicalSteamGenerator
  "Once-through helical-tube SG of 90 MW for the iPWR (assumptions from IRIS and SMART, docs/ASSUMPTIONS.md)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;

  // Nominal point (decision of 2026-09-28: primary as in the two-loop PWR, superheated steam at 5.5 MPa)
  parameter SI.Power Q_nom = 90e6 "Nominal power of one module (half of the reactor)";
  parameter SI.AbsolutePressure p_vapore = 5.5e6 "Steam pressure at the outlet";
  parameter SI.Temperature T_alimento = 414.85 "Feedwater at 141.7 °C (cycle of the two-loop PWR, S-01)";
  parameter SI.MassFlowRate m_vapore = 39.6
    "Steam flow: Q_nom/(h(5.5 MPa, 295 °C) - h(141.7 °C)) = 90 MW/2.27 MJ/kg";
  parameter SI.MassFlowRate m_primario = 560 "Primary flow over the module (half of 1120 kg/s)";

  // Helical tubes (secondary side, inside the tubes, upward flow)
  parameter Integer N_tubi = 420 "Number of tubes: G about 690 kg/m2s at the nominal flow (IRIS: 656 tubes for 125 MW)";
  parameter SI.Length D_i = 0.0132 "Inner diameter (IRIS: 17.46 x 2.1 mm)";
  parameter SI.Length s_tubo = 2.1e-3 "Wall thickness";
  parameter SI.Length L_tubo = 52
    "Length of a tube: tuned with TestGeneratoreVaporeElicoidale (44 m: 87.3 MW and 3 K of superheat; 52 m: 90.8 MW and 26 K with 20 finite-volume nodes, 35.4 K with 80, about 37.4 K in the Richardson limit, G-12). Longer than IRIS (about 32 m) because the hot leg is at 310 °C instead of 330: less temperature difference in the post-dryout";
  parameter SI.Length D_spira = 1.1 "Mean coil diameter (IRIS: from 0.64 to 1.62 m)";
  parameter SI.Length H = 8 "Height of the bundle (difference in elevation between feedwater inlet and steam outlet)";
  parameter Real x_dryout(unit="1") = 0.85 "Dryout quality (ASSUMPTIONS A-TH-14)";
  parameter SI.ThermalConductivity lambda_tubo = 16 "Conductivity of Inconel 690";
  parameter SI.Density rho_tubo = 8190 "Density of Inconel 690";
  parameter SI.SpecificHeatCapacity c_tubo = 450 "Specific heat of Inconel 690";
  final parameter SI.Area A_tubi = N_tubi*Modelica.Constants.pi*D_i^2/4 "Flow area of the tubes";
  final parameter SI.Area A_parete = N_tubi*Modelica.Constants.pi*(D_i + s_tubo)*L_tubo
    "Mean area of the tube wall";

  // Primary side (shell, across the bundle): used by the integral primary and by the test models
  parameter SI.Area A_primario = 0.5 "Flow area of the primary in the bundle (about 1.5 m/s)";
  parameter SI.Length D_h_primario = 0.025
    "Hydraulic diameter of the bundle: 4 (p^2 - pi D_e^2/4)/(pi D_e) with pitch 1.4 D_e";
  parameter SI.PressureDifference dp_primario = 50e3 "Nominal pressure drop of the primary in the bundle (assumption)";

  // Steady-state profile at the design point (G-07), 20 nodes from the bottom: initial values of the models coupled to the reactor.
  // Extracted from TestGeneratoreVaporeElicoidale at 1199 s with scripts/profilo_regime_gv.py (to rerun if the module changes)
  parameter SI.SpecificEnthalpy h_tubi_regime[20] = {880476, 1044615, 1141314, 1204882, 1273564, 1348939, 1431777,
    1522730, 1622458, 1731676, 1851168, 1981788, 2124456, 2280124, 2449667, 2569806, 2660382, 2754215, 2841114, 2892653}
    "Enthalpy in the tube nodes at steady state (90.8 MW, 26 K of superheat)";
  parameter SI.Temperature T_parete_regime[20] = {521.53, 538.48, 548.29, 553.31, 553.61, 553.80, 553.99, 554.21, 554.47,
    554.75, 555.08, 555.43, 555.83, 556.27, 556.77, 564.40, 569.18, 569.97, 571.91, 576.88}
    "Wall temperature at steady state";

  annotation (Documentation(info="<html>
<p>Sources for the geometry: M.D. Carelli et al., <em>The design and safety features of the IRIS reactor</em>,
Nucl. Eng. Des. 230 (2004) 151-167 (once-through helical SGs, 8 modules of about 125 MW, 656 tubes of 17.46 mm
about 32 m long, steam at 5.8 MPa and 317 °C); K.K. Kim et al., <em>SMART: the first licensed advanced integral
reactor</em>, J. Energy Power Eng. 8 (2014). The number of tubes and the length are scaled to 90 MW per module with the
mass flux of IRIS; the length is tuned with <code>TestHelicalSteamGenerator</code>.</p>
</html>"));
end HelicalSteamGenerator;
