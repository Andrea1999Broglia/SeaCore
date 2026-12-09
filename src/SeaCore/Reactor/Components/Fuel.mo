within SeaCore.Reactor.Components;
model Fuel "Fuel thermal model with nNodi axial nodes (lumped with nNodi = 1)"
  import Modelica.Units.SI;

  parameter Integer nNodi(min=1) = 1 "Number of axial nodes";
  parameter SI.HeatCapacity C "Total heat capacity of the fuel";
  parameter SI.ThermalConductance UA "Total fuel-coolant conductance";
  parameter Real forma[nNodi](each unit="1") = fill(1/nNodi, nNodi)
    "Axial power distribution (sum = 1)";
  parameter Boolean inizioStazionario = true "true: temperatures at steady state at the start" annotation (Evaluate=true);
  parameter SI.Temperature T_start = 900 "Initial temperature if not steady";

  Modelica.Blocks.Interfaces.RealInput P(unit="W") "Thermal power deposited in the fuel";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b heatPorts[nNodi] "Towards the coolant";
  Modelica.Blocks.Interfaces.RealOutput T_media(unit="K") "Mean fuel temperature (weighted with the shape)";

  SI.Temperature T[nNodi](each start=T_start) "Fuel temperatures";

initial equation
  if inizioStazionario then
    der(T) = zeros(nNodi);
  else
    T = fill(T_start, nNodi);
  end if;

equation
  assert(abs(sum(forma) - 1) < 1e-6, "The sum of 'forma' must be 1");
  for i in 1:nNodi loop
    C/nNodi*der(T[i]) = forma[i]*P + heatPorts[i].Q_flow;
    heatPorts[i].Q_flow = UA/nNodi*(heatPorts[i].T - T[i]);
  end for;
  T_media = forma*T;

  annotation (Documentation(info="<html>
<p>Each node i: C/n*dT_i/dt = forma_i*P - UA/n*(T_i - T_coolant_i).
Capacity and conductance are distributed uniformly; the power follows the axial shape.
Time constant of each node tau = C/UA.</p>
<p>The mean temperature for the Doppler feedback is weighted with the power shape
(approximation of the neutron importance).</p>
</html>"));
end Fuel;
