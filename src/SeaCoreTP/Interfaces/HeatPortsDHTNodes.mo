within SeaCoreTP.Interfaces;
model HeatPortsDHTNodes "Adapter: N - 1 MSL heat ports (one per element) to a ThermoPower DHTNodes terminal of N nodes"
  parameter Integer N(min=2) = 2 "Number of nodes on the ThermoPower side";
  parameter Modelica.Units.SI.Area S "Heat transfer surface of the pipe (all tubes)";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts[N - 1] "MSL side, one port per element (between nodes j and j + 1)"
    annotation (Placement(transformation(extent={{-10,40},{10,60}})));
  ThermoPower.Thermal.DHTNodes DHT_port(N=N) "ThermoPower side"
    annotation (Placement(transformation(extent={{-40,-60},{40,-40}})));
protected
  final parameter Modelica.Units.SI.Area S_nodo[N] = S/(N - 1)*cat(1, {0.5}, fill(1.0, N - 2), {0.5})
    "Surface of each node: half an element at the ends, as the ThermoPower vector D";
equation
  for j in 1:N - 1 loop
    heatPorts[j].T = (DHT_port.T[j] + DHT_port.T[j + 1])/2 "Element temperature: mean of its two nodes";
  end for;
  // Each element gives half of its heat to each of its two nodes (lumped distribution)
  DHT_port.phi[1]*S_nodo[1] + heatPorts[1].Q_flow/2 = 0;
  for i in 2:N - 1 loop
    DHT_port.phi[i]*S_nodo[i] + (heatPorts[i - 1].Q_flow + heatPorts[i].Q_flow)/2 = 0;
  end for;
  DHT_port.phi[N]*S_nodo[N] + heatPorts[N - 1].Q_flow/2 = 0;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,40},{100,-40}}, lineColor={0,0,0}, fillColor={255,235,215}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,25},{90,-25}}, textColor={0,0,0}, textString="MSL / TP"),
      Text(extent={{-150,-70},{150,-110}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Compatibility component (TP-D-04, MT-16) between the volume-wise heat ports of SeaCore (one per element of the pipe)
and the nodal terminal of a ThermoPower finite-element pipe (<code>Flow1DFEM</code>, heat flux at the N nodes). Element
<i>j</i> lies between nodes <i>j</i> and <i>j</i> + 1: its port sees the mean of the two node temperatures and its heat
goes half to each node, as a flux over the surface of the node (S/(N &minus; 1), half at the ends). The total heat is the
one the ThermoPower pipe computes, Q = N<sub>t</sub> &omega; D&middot;&phi;, so energy is conserved exactly.</p>
</html>"));
end HeatPortsDHTNodes;
