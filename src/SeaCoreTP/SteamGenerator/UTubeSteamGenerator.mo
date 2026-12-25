within SeaCoreTP.SteamGenerator;
model UTubeSteamGenerator "U-tube SG of SeaCoreTP: ThermoPower tube wall (MetalTubeFV) and SeaCore Åström-Bell secondary side"
  import Modelica.Units.SI;
  import ThermoPower.Choices.Init.Options;
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Secondary medium" annotation (choicesAllMatching=true);

  parameter SeaCore.SteamGenerator.Data.UTubeSteamGenerator d = SeaCore.SteamGenerator.Data.UTubeSteamGenerator()
    "SG data";
  parameter Integer n = 10 "Wall nodes (equal to the tube nodes of the primary side)";
  parameter SI.Position r[3] = {0, 3.5, 3} "Centre of the tube bundle in the ship frame";
  parameter Boolean regimeIniziale = true "Steady-state initialization (wall and secondary)" annotation (Evaluate=true);
  parameter SI.Temperature T_parete_start = 563.15 "Initial wall temperature (if not at steady state)";
  parameter SI.Length livello_start = d.livello_nom "Initial level";
  parameter Medium.AbsolutePressure p_start = d.p_nom "Initial pressure";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_primario[n] "Inner face of the tubes (towards the primary)"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Fluid.Interfaces.FluidPort_a port_alimento(redeclare package Medium = Medium) "Feedwater"
    annotation (Placement(transformation(extent={{-10,-110},{10,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_vapore(redeclare package Medium = Medium) "Steam"
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));

  ThermoPower.Thermal.MetalTubeFV parete(Nw=n, Nt=d.N_tubi, L=d.L_tubo, rint=d.D_i/2, rext=d.D_i/2 + d.s_tubo,
    rhomcm=d.rho_tubo*d.c_tubo, lambda=d.lambda_tubo, WallRes=true, Tvolstart=fill(T_parete_start, n),
    initOpt=if regimeIniziale then Options.steadyState else Options.fixedState)
    "U-tubes: ThermoPower cylindrical wall in Inconel 690 (inner side: primary; outer side: boiling)"
    annotation (Placement(transformation(extent={{-32,-18},{32,18}}, rotation=90, origin={-45,0})));
  SeaCoreTP.Interfaces.HeatPortsDHTVolumes adattatoreInt(N=n) "Primary heat ports to the inner surface"
    annotation (Placement(transformation(extent={{-18,-9},{18,9}}, rotation=90, origin={-76,0})));
  SeaCoreTP.Interfaces.HeatPortsDHTVolumes adattatoreEst(N=n) "Outer surface to the secondary heat ports"
    annotation (Placement(transformation(extent={{-18,-9},{18,9}}, rotation=-90, origin={-15,0})));
  SeaCore.SteamGenerator.Components.SecondarySide secondario(redeclare package Medium = Medium, d=d, n=n,
    r=r, regimeIniziale=regimeIniziale, livello_start=livello_start, p_start=p_start)
    "Lumped recirculating secondary side of SeaCore (TP-D-25, L-TP-17)"
    annotation (Placement(transformation(extent={{13,-32},{77,52}})));

  SI.HeatFlowRate Q_primario = sum(heatPorts_primario.Q_flow) "Power received from the primary";
  SI.HeatFlowRate Q_secondario = secondario.Q "Power given to the secondary";
  SI.AbsolutePressure p_vapore = secondario.p "Steam pressure";
  SI.Length livello = secondario.livello "Level in the dome";

equation
  connect(heatPorts_primario, adattatoreInt.heatPorts)
    annotation (Line(points={{-100,0},{-80.5,0}}, color={191,0,0}, thickness=0.5));
  connect(adattatoreInt.DHT_port, parete.int)
    annotation (Line(points={{-71.5,-0},{-50.4,0}}, color={255,127,0}, thickness=0.25));
  connect(parete.ext, adattatoreEst.DHT_port)
    annotation (Line(points={{-39.42,-0},{-19.5,-0}}, color={255,127,0}, thickness=0.25));
  connect(adattatoreEst.heatPorts, secondario.heatPorts)
    annotation (Line(points={{-10.5,0},{-10.5,-55},{45,-55},{45,-32}}, color={191,0,0}, thickness=0.5));
  connect(port_alimento, secondario.port_alimento)
    annotation (Line(points={{0,-100},{0,-75},{6,-75},{6,10},{13,10}}, color={0,127,255}, thickness=0.5));
  connect(secondario.port_vapore, port_vapore)
    annotation (Line(points={{45,52},{45,75},{0,75},{0,100}}, color={0,127,255}, thickness=0.5));
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Polygon(points={{-40,-98},{40,-98},{40,20},{65,45},{65,85},{40,98},{-40,98},{-65,85},{-65,45},{-40,20},{-40,-98}}, lineColor={0,0,0}, fillColor={225,238,255}, fillPattern=FillPattern.Solid),
      Line(points={{-65,50},{65,50}}, color={0,127,255}, thickness=0.75),
      Line(points={{-30,-98},{-30,-10},{-18,19},{18,19},{30,-10},{30,-98}}, color={191,0,0}, thickness=0.75),
      Line(points={{-20,-98},{-20,-10},{-12,16},{12,16},{20,-10},{20,-98}}, color={191,0,0}, thickness=0.75),
      Line(points={{-10,-98},{-10,-10},{-6,13},{6,13},{10,-10},{10,-98}}, color={191,0,0}, thickness=0.75),
      Ellipse(extent={{-50,65},{-43,58}}, lineColor={0,127,255}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{-20,78},{-13,71}}, lineColor={0,127,255}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{12,68},{19,61}}, lineColor={0,127,255}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{40,76},{47,69}}, lineColor={0,127,255}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}})),
    Documentation(info="<html>
<p>Phase F7 of SeaCoreTP: interface, data and result names of <code>SeaCore.SteamGenerator.UTubeSteamGenerator</code>. The wall of
the tubes is the ThermoPower <code>MetalTubeFV</code> (cylindrical; the SeaCore <code>PlaneWall</code> is plane, with the same heat
capacity and a conduction resistance that differs by the order of (s/D)&sup2;). The secondary side is the SeaCore
<code>SecondarySide</code>: ThermoPower has no lumped recirculating U-tube steam generator (L-TP-17).</p>
</html>"));
end UTubeSteamGenerator;
