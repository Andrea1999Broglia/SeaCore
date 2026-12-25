within SeaCoreTP.ThermalHydraulics;
model ShipFlow1DFV "ThermoPower Flow1DFV, unchanged, with the static head of the ship's effective gravity in series"
  import ThermoPower.Choices.Flow1D.HCtypes;
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialMedium "Medium model";
  parameter Modelica.Units.SI.Position r_a[3] = {0, 0, 0} "Position of the inlet in the ship frame";
  parameter Modelica.Units.SI.Position r_b[3] = {1, 0, 0} "Position of the outlet in the ship frame";
  outer SeaCore.Environment.ShipMotion nave "Ship motion and effective gravity";
  replaceable ThermoPower.Water.Flow1DFV tubo(redeclare package Medium = Medium, final H=0,
    win(start=tubo.wnom/tubo.Nt), wout(start=tubo.wnom/tubo.Nt))
    constrainedby ThermoPower.Water.Flow1DFV
    "ThermoPower pipe without its own static head (H = 0); start of the end flows at the nominal flow (MT-24)"
    annotation (Placement(transformation(extent={{-32,-32},{32,32}})));
  ThermoPower.Water.FlangeA infl(redeclare package Medium = Medium) "Inlet"
    annotation (Placement(transformation(extent={{-110,-10},{-90,10}})));
  ThermoPower.Water.FlangeB outfl(redeclare package Medium = Medium) "Outlet"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));
  ThermoPower.Thermal.DHTVolumes wall(final N=tubo.Nw) "Lateral heat transfer, as the wall of the ThermoPower pipe"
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
  final parameter Modelica.Units.SI.Length dr[3] = (r_b - r_a)/(N - 1) "Vector of one volume, inlet to outlet";
  final parameter Modelica.Units.SI.Position r_vol[N - 1, 3] = {r_a + (j - 0.5)*dr for j in 1:N - 1}
    "Midpoints of the volumes";
equation
  Dpstat = -sum((tubo.rho[j] + tubo.rho[j + 1])/2*SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, r_vol[j, :])*dr
    for j in 1:N - 1);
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
<p>Ship version of <code>ThermoPower.Water.Flow1DFV</code> (TP-D-08). The ThermoPower pipe is used <b>unchanged</b>
with <code>H = 0</code>; the static head is added in series by two <code>StaticHead</code> elements and computed with
the effective gravity of <code>outer SeaCore.Environment.ShipMotion nave</code> at the midpoint of each volume:</p>
<p>Dpstat = &minus;&Sigma;<sub>j</sub> &rho;&#772;<sub>j</sub> g<sub>eff</sub>(r<sub>j</sub>)&middot;&Delta;r,
&nbsp; &rho;&#772;<sub>j</sub> = (&rho;<sub>j</sub> + &rho;<sub>j+1</sub>)/2, &nbsp; &Delta;r = (r_b &minus; r_a)/(N &minus; 1),</p>
<p>the same average density per volume as ThermoPower, whose term is g&middot;l&middot;dzdx&middot;&Sigma;&rho;&#772;<sub>j</sub>.
The head is split as in ThermoPower so that the pressure state of the pipe sees the same head: all upstream with
<code>HydraulicCapacitance = Downstream</code> (ThermoPower: p = outlet pressure), all downstream with
<code>Upstream</code>, half and half with <code>Middle</code>. With the ship at rest the equations are those of
<code>Flow1DFV</code> with <code>H = (r_b - r_a)[3]</code>. The positions are a straight line from r_a to r_b, as in
<code>SeaCore.ThermalHydraulics.Pipe</code> (A-TH-07); the pipe length <code>tubo.L</code> may be longer (helical
or bent path).</p>
<p>Parameters of the ThermoPower pipe go in the modifier of <code>tubo</code>; the medium is set once on this model.</p>
</html>"));
end ShipFlow1DFV;
