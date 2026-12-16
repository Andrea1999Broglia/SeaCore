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

  Modelica.Blocks.Interfaces.RealInput P(unit="W") "Thermal power deposited in the fuel"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b heatPorts[nNodi] "Towards the coolant"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));
  Modelica.Blocks.Interfaces.RealOutput T_media(unit="K") "Mean fuel temperature (weighted with the shape)"
    annotation (Placement(transformation(extent={{100,-70},{120,-50}})));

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

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-80,100},{80,-100}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.Solid, radius=20),
      Rectangle(extent={{-58,88},{-32,-88}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid, radius=6),
      Rectangle(extent={{-13,88},{13,-88}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid, radius=6),
      Rectangle(extent={{32,88},{58,-88}}, lineColor={255,127,80}, fillColor={255,127,80}, fillPattern=FillPattern.Solid, radius=6),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Each node i: C/n*dT_i/dt = forma_i*P - UA/n*(T_i - T_coolant_i).
Capacity and conductance are distributed uniformly; the power follows the axial shape.
Time constant of each node tau = C/UA.</p>
<p>The mean temperature for the Doppler feedback is weighted with the power shape
(approximation of the neutron importance).</p>
</html>"));
end Fuel;
