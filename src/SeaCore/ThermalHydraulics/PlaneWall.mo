within SeaCore.ThermalHydraulics;
model PlaneWall "Thin wall with N nodes along the path: heat capacity and conduction through the thickness"
  import Modelica.Units.SI;

  parameter Integer nNodi(min=1) = 1 "Number of nodes along the path";
  parameter SI.Area A "Wall area (one face)";
  parameter SI.Length s "Thickness";
  parameter SI.ThermalConductivity lambda = 16 "Conductivity (default: stainless steel / Inconel)";
  parameter SI.Density rho = 8000 "Density of the material";
  parameter SI.SpecificHeatCapacity c = 500 "Specific heat of the material";

  parameter Boolean regimeIniziale = true "true: der(T) = 0 at the start; false: T = T_start"
    annotation (Evaluate=true, Dialog(tab="Initialization"));
  parameter SI.Temperature T_start = 573.15 "Initial temperature" annotation (Dialog(tab="Initialization"));
  parameter SI.Temperature T_start_nodi[nNodi] = fill(T_start, nNodi)
    "Initial temperature per node (profile; uniform T_start by default)" annotation (Dialog(tab="Initialization"));

  final parameter SI.HeatCapacity C = rho*c*A*s "Total heat capacity";
  final parameter SI.ThermalConductance G = lambda*A/s "Total conductance from face to face";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_a[nNodi] "Face a"
    annotation (Placement(transformation(extent={{-10,40},{10,60}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b heatPorts_b[nNodi] "Face b"
    annotation (Placement(transformation(extent={{-10,-60},{10,-40}})));
  SI.Temperature T[nNodi](start=T_start_nodi) "Mean temperature through the thickness";
  SI.HeatFlowRate Q_ab = sum(heatPorts_a.Q_flow) "Heat entering from face a";

initial equation
  if regimeIniziale then
    der(T) = zeros(nNodi);
  else
    T = T_start_nodi;
  end if;

equation
  for i in 1:nNodi loop
    C/nNodi*der(T[i]) = heatPorts_a[i].Q_flow + heatPorts_b[i].Q_flow;
    // Half thickness between the face and the node: conductance 2G
    heatPorts_a[i].Q_flow = 2*G/nNodi*(heatPorts_a[i].T - T[i]);
    heatPorts_b[i].Q_flow = 2*G/nNodi*(heatPorts_b[i].T - T[i]);
  end for;

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,40},{100,-40}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.Backward),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-28}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,40},{100,-40}}, lineColor={0,0,0}, fillColor={135,135,135}, fillPattern=FillPattern.Backward),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Thin wall with N nodes along the path", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="C/N dT_i/dt = Q_a,i + Q_b,i", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="Q_a,i = 2 G/N (T_a,i - T_i)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="Q_b,i = 2 G/N (T_b,i - T_i)", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="C = ρ c A s,   G = λ A/s", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>For each node i (a 1/nNodi stretch of the wall):</p>
<pre>  C/n * dT_i/dt = Q_a,i + Q_b,i,     Q_a,i = 2G/n (T_a,i - T_i),     Q_b,i = 2G/n (T_b,i - T_i)</pre>
<p>with C = rho c A s and G = lambda A/s. At steady state the resistance between the two faces is 1/G (plane wall).
For a tube with s &lt;&lt; diameter the error with respect to the cylindrical formula is of the order of s/D.
No axial conduction.</p>
</html>"));
end PlaneWall;
