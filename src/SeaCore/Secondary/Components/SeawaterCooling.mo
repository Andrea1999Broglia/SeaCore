within SeaCore.Secondary.Components;
model SeawaterCooling "Sea water in the condenser tubes: heat removed with ε-NTU at uniform condensing temperature"
  import Modelica.Units.SI;

  parameter SI.ThermalConductance UA "Global conductance (tubes, fouling, condensation)";
  parameter SI.SpecificHeatCapacity cp = 4000 "Specific heat of sea water";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port "Steam side (condensing temperature)";
  Modelica.Blocks.Interfaces.RealInput m_flow(unit="kg/s") "Sea-water flow";
  Modelica.Blocks.Interfaces.RealInput T_mare(unit="K") "Sea-water inlet temperature";

  Real NTU(unit="1") = UA/(max(m_flow, 1e-3)*cp);
  SI.HeatFlowRate Q = port.Q_flow "Heat removed";
  SI.Temperature T_uscita = T_mare + Q/(max(m_flow, 1e-3)*cp) "Sea-water outlet temperature";

equation
  port.Q_flow = m_flow*cp*(port.T - T_mare)*(1 - exp(-NTU));

  annotation (Documentation(info="<html>
<p>Q = m cp (T_cond - T_sea)(1 - exp(-UA/(m cp))): heat exchanger with one fluid at uniform temperature (condensation).</p>
</html>"));
end SeawaterCooling;
