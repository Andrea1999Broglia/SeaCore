within SeaCoreTP.ThermalHydraulics;
model ShipFlow1DFEM "ThermoPower Flow1DFEM, unchanged, with the static head of the ship's effective gravity in series (flow reversal allowed)"
  import ThermoPower.Choices.Flow1D.HCtypes;
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialMedium "Medium model";
  parameter Modelica.Units.SI.Position r_a[3] = {0, 0, 0} "Position of the inlet in the ship frame";
  parameter Modelica.Units.SI.Position r_b[3] = {1, 0, 0} "Position of the outlet in the ship frame";
  outer SeaCore.Environment.ShipMotion nave "Ship motion and effective gravity";
  replaceable ThermoPower.Water.Flow1DFEM tubo(redeclare package Medium = Medium, final H=0)
    constrainedby ThermoPower.Water.Flow1DFEM "ThermoPower pipe without its own static head (H = 0)"
    annotation (Placement(transformation(extent={{-32,-32},{32,32}})));
  ThermoPower.Water.FlangeA infl(redeclare package Medium = Medium) "Inlet"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  ThermoPower.Water.FlangeB outfl(redeclare package Medium = Medium) "Outlet"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));
  ThermoPower.Thermal.DHTNodes wall(final N=tubo.N) "Lateral heat transfer, as the wall of the ThermoPower pipe (nodes)"
    annotation (Placement(transformation(extent={{-40,40},{40,60}})));
  StaticHead testaIngresso(redeclare package Medium = Medium) "Part of the static head upstream of the pipe"
    annotation (Placement(transformation(extent={{-75,-15},{-45,15}})));
  StaticHead testaUscita(redeclare package Medium = Medium) "Part of the static head downstream of the pipe"
    annotation (Placement(transformation(extent={{45,-15},{75,15}})));
  Modelica.Units.SI.Pressure Dpstat "Pressure drop due to static head, inlet minus outlet (single tube = total)";
  final parameter Real fIngresso = if tubo.HydraulicCapacitance == HCtypes.Downstream then 1
    elseif tubo.HydraulicCapacitance == HCtypes.Upstream then 0 else 0.5
    "Fraction of the head upstream of the pipe: the pressure state of the pipe sees the same head as in ThermoPower";
  final parameter Integer posizioneCapacita = if tubo.HydraulicCapacitance == HCtypes.Downstream then 1
    elseif tubo.HydraulicCapacitance == HCtypes.Upstream then 2 else 3
    "1: head all upstream, 2: all downstream, 3: half and half; structural, so that a zero share is not an equation
    (Dymola would differentiate it in the index reduction when the pressure state is fixed by a boundary, MT-25)"
    annotation (Evaluate=true);
protected
  final parameter Integer N = tubo.N "Number of nodes of the pipe";
  final parameter Modelica.Units.SI.Length dr[3] = (r_b - r_a)/(N - 1) "Vector of one element, inlet to outlet";
  final parameter Modelica.Units.SI.Position r_nodo[N, 3] = {r_a + (i - 1)*dr for i in 1:N} "Positions of the nodes";
  final parameter Real peso[N] = cat(1, {0.5}, fill(1.0, N - 2), {0.5})
    "Weight of each node in the head, as the ThermoPower vector D/l (half an element at the ends)";
equation
  Dpstat = -sum(peso[i]*tubo.rho[i]*SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, r_nodo[i, :])*dr for i in 1:N);
  if posizioneCapacita == 1 then
    testaIngresso.dp = Dpstat;
    testaUscita.dp = 0;
  elseif posizioneCapacita == 2 then
    testaIngresso.dp = 0;
    testaUscita.dp = Dpstat;
  else
    testaIngresso.dp = fIngresso*Dpstat;
    testaUscita.dp = (1 - fIngresso)*Dpstat;
  end if;
  connect(infl, testaIngresso.flangeA)
    annotation (Line(points={{-100,0},{-75,0}}, color={0,127,255}, thickness=0.5));
  connect(testaIngresso.flangeB, tubo.infl)
    annotation (Line(points={{-45,0},{-32,0}}, color={0,127,255}, thickness=0.5));
  connect(tubo.outfl, testaUscita.flangeA)
    annotation (Line(points={{32,0},{45,0}}, color={0,127,255}, thickness=0.5));
  connect(testaUscita.flangeB, outfl)
    annotation (Line(points={{75,0},{100,0}}, color={0,127,255}, thickness=0.5));
  connect(wall, tubo.wall)
    annotation (Line(points={{0,50},{0,16}}, color={255,127,0}, thickness=0.25));
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,40},{100,-40}}, lineColor={0,0,0}, fillColor={0,127,255}, fillPattern=FillPattern.HorizontalCylinder),
      Line(points={{-55,0},{55,0}}, color={255,255,255}, thickness=1, arrow={Arrow.None,Arrow.Filled}),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Text(extent={{-98,-40},{98,-53}}, textColor={0,0,0}, textString="ThermoPower pipe unchanged, with H = 0"),
      Text(extent={{-98,-57},{98,-70}}, textColor={0,0,0}, textString="static head of g_eff(r) in series (TP-D-08)")}),
    Documentation(info="<html>
<p>Ship version of <code>ThermoPower.Water.Flow1DFEM</code> (finite elements, MT-16), for the branches whose flow
reverses: the ThermoPower finite-volume pipe <code>Flow1DFV</code> does not allow flow reversal (its documentation
points to <code>Flow1DFEM</code>, and it stops on an assert below &minus;0.1 % of the nominal flow). As
<code>ShipFlow1DFV</code> (TP-D-08), the ThermoPower pipe is used <b>unchanged</b> with <code>H = 0</code> and the static
head of the effective gravity of <code>outer SeaCore.Environment.ShipMotion nave</code> is added in series by two
<code>StaticHead</code> elements, here with the nodal densities and the weights of the ThermoPower head
(D = l/2 at the end nodes, l at the inner ones):</p>
<p>Dpstat = &minus;&Sigma;<sub>i</sub> w<sub>i</sub> &rho;<sub>i</sub> g<sub>eff</sub>(r<sub>i</sub>)&middot;&Delta;r,
&nbsp; w<sub>i</sub> = D<sub>i</sub>/l, &nbsp; &Delta;r = (r_b &minus; r_a)/(N &minus; 1),</p>
<p>so with the ship at rest it equals the ThermoPower term g&middot;dzdx&middot;&rho;&middot;D with
<code>H = (r_b - r_a)[3]</code>. The head is split as in ThermoPower (all upstream with <code>Downstream</code>
capacitance, all downstream with <code>Upstream</code>, half and half with <code>Middle</code>). The wall is a
<code>DHTNodes</code> terminal (heat flux at the nodes), as in <code>Flow1DFEM</code>.</p>
</html>"));
end ShipFlow1DFEM;
