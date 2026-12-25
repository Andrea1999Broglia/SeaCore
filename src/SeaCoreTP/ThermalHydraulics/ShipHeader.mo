within SeaCoreTP.ThermalHydraulics;
model ShipHeader "ThermoPower Header, unchanged (H = 0), with nPorts ports at their positions: static head of the effective gravity from the centre to each port"
  import Modelica.Units.SI;
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialMedium "Medium model";
  parameter Integer nPorts(min=1) = 2 "Number of ports";
  parameter Boolean ingresso[nPorts] = cat(1, {true}, fill(false, nPorts - 1))
    "true: the port joins the inlet flange of the header (inflow in design conditions); false: the outlet flange"
    annotation (Evaluate=true);
  parameter SI.Volume V "Inner volume";
  parameter SI.Position r[3] = {0, 0, 0} "Centre of the header in the ship frame";
  parameter SI.Position r_porte[nPorts, 3] = fill(r, nPorts) "Positions of the ports in the ship frame";
  parameter SI.AbsolutePressure pstart "Initial pressure (centre)";
  parameter SI.SpecificEnthalpy hstart "Initial enthalpy";
  parameter Boolean noInitialPressure = false "Remove the initial equation on pressure";
  outer SeaCore.Environment.ShipMotion nave "Ship motion and effective gravity";
  ThermoPower.Water.Header collettore(redeclare package Medium = Medium, V=V, final H=0, pstart=pstart,
    hstart=hstart, noInitialPressure=noInitialPressure) "ThermoPower header, unchanged, without its own head"
    annotation (Placement(transformation(extent={{-32,-12},{32,52}})));
  ThermoPower.Water.FlangeA ports[nPorts](redeclare each package Medium = Medium) "Ports, at r_porte"
    annotation (Placement(transformation(extent={{-40,-110},{40,-90}})));
  StaticHead testa[nPorts](redeclare each package Medium = Medium) "Static head from each port to the centre"
    annotation (Placement(transformation(extent={{-15,-15},{15,15}}, rotation=90, origin={0,-55})));
  SI.Density rho = collettore.M/V "Density in the header";
equation
  for k in 1:nPorts loop
    testa[k].dp = rho*SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, (r_porte[k, :] + r)/2)*(r_porte[k, :] - r);
    connect(ports[k], testa[k].flangeA)
      annotation (Line(points={{0,-100},{-0,-70}}, color={0,127,255}, thickness=0.5));
    if ingresso[k] then
      connect(testa[k].flangeB, collettore.inlet)
        annotation (Line(points={{0,-40},{0,-25},{-50,-25},{-50,20},{-32.32,20}}, color={0,127,255}, thickness=0.5));
    else
      connect(testa[k].flangeB, collettore.outlet)
        annotation (Line(points={{0,-40},{0,-25},{50,-25},{50,20},{32,20}}, color={0,127,255}, thickness=0.5));
    end if;
  end for;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Ellipse(extent={{-90,90},{90,-90}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.Sphere),
      Text(extent={{-40,30},{40,-30}}, textColor={255,255,255}, textString="TP"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Text(extent={{-98,82},{98,69}}, textColor={0,0,0}, textString="ThermoPower header unchanged, with H = 0")}),
    Documentation(info="<html>
<p>Ship version of <code>ThermoPower.Water.Header</code> (TP-D-08), which is used <b>unchanged</b> with
<code>H = 0</code> and two flanges. Each port reaches the header through a <code>StaticHead</code> element that
carries p<sub>port</sub> &minus; p = &rho; g<sub>eff</sub>(m<sub>k</sub>)&middot;(r<sub>k</sub> &minus; r), with the
effective gravity of <code>outer SeaCore.Environment.ShipMotion nave</code> at the midpoint m<sub>k</sub> between centre
and port, as in <code>SeaCore.ThermalHydraulics.Volume</code>.</p>
<p>The ThermoPower header has one inlet and one outlet flange and computes the enthalpy flow of each flange with
<code>actualStream</code> on its net flow: several ports on one flange are correct only while their flows have the same
direction. Ports are therefore assigned to the flange of their design direction (<code>ingresso</code>); a port whose
flow reverses against the others of its flange carries the header enthalpy instead of its own (A-TP-TH-03).</p>
</html>"));
end ShipHeader;
