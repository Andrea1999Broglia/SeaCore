within SeaCore.SteamGenerator.Interfaces;
partial model OnceThroughModule
  "Common interface of the once-through SG modules (finite volume and quasi-static): ports, positions and summary quantities"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Secondary medium" annotation (choicesAllMatching=true);

  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator d =
    SeaCore.SteamGenerator.Data.HelicalSteamGenerator() "SG data";
  parameter Integer n = 20 "Wall nodes (equal to the nodes of the primary side)";
  parameter SI.Position r_ingresso[3] = {0, 0, 0} "Feedwater inlet (bottom of the bundle) in the ship frame";
  parameter SI.Position r_uscita[3] = r_ingresso + {0, 0, d.H} "Steam outlet (top of the bundle) in the ship frame";
  parameter Medium.AbsolutePressure p_start = d.p_vapore "Initial secondary pressure";
  parameter Medium.Temperature T_start = d.T_alimento "Initial secondary temperature (tubes full of liquid)";
  parameter SI.Temperature T_parete_start = 553.15 "Initial wall temperature";
  parameter SI.Temperature T_parete_start_nodi[n] = fill(T_parete_start, n) "Initial wall temperature per node";
  parameter Medium.SpecificEnthalpy h_start_tubi[n] = fill(Medium.specificEnthalpy_pTX(p_start, T_start, Medium.X_default), n)
    "Initial enthalpy profile along the tubes, n equally spaced points from the bottom (for example Dati.h_tubi_regime)";
  final parameter SI.Area A_parete = d.A_parete "Mean area of the tube wall";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_primario[n]
    "Face of the wall towards the primary; node i goes from the bottom upwards";
  Modelica.Fluid.Interfaces.FluidPort_a port_alimento(redeclare package Medium = Medium) "Feedwater (bottom)";
  Modelica.Fluid.Interfaces.FluidPort_b port_vapore(redeclare package Medium = Medium) "Steam (top)";

  SI.HeatFlowRate Q_primario = sum(heatPorts_primario.Q_flow) "Power received from the primary";
  SI.HeatFlowRate Q_secondario "Power given by the wall to the fluid in the tubes";
  SI.AbsolutePressure p_vapore = port_vapore.p "Steam pressure";
  SI.Temperature T_vapore "Steam temperature at the outlet";
  SI.TemperatureDifference surriscaldamento "Superheat at the outlet (negative if the outlet is not superheated)";
  Real x_uscita(unit="1") "Equilibrium quality at the outlet";
  SI.Mass M_secondario "Mass of water and steam in the tubes";
  SI.Energy U_secondario "Internal energy of the fluid in the tubes";
  SI.MassFlowRate m_vapore_uscita "Flow leaving the top (positive towards the steam line)";
  SI.SpecificEnthalpy h_vapore_uscita "Enthalpy of the fluid at the outlet";
  annotation (Documentation(info="<html>
<p>Common interface of the once-through SG module (iPWR): the finite-volume model
<code>HelicalSteamGenerator</code> and the quasi-static model <code>HelicalSteamGeneratorQS</code>
extend it, so the ship and the benches choose the model with a <code>replaceable</code> without changing connections or
summary quantities (the moving-boundary model that also extended it was dropped, finding G-13).</p>
</html>"));
end OnceThroughModule;
