within SeaCoreTP.ThermalHydraulics;
model ShipFlow1DFV2ph
  "ThermoPower Flow1DFV2ph, unchanged, with the static head of the ship's effective gravity in series"
  import ThermoPower.Choices.Flow1D.HCtypes;
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Medium model";
  parameter Modelica.Units.SI.Position r_a[3] = {0, 0, 0} "Position of the inlet in the ship frame";
  parameter Modelica.Units.SI.Position r_b[3] = {1, 0, 0} "Position of the outlet in the ship frame";
  outer SeaCore.Environment.ShipMotion nave "Ship motion and effective gravity";
  replaceable ThermoPower.Water.Flow1DFV2ph tubo(redeclare package Medium = Medium, final H=0)
    constrainedby ThermoPower.Water.Flow1DFV2ph "ThermoPower two-phase pipe without its own static head (H = 0)"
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
  Modelica.Units.SI.Density rhobar[N - 1] "Average density of each volume, as computed inside the ThermoPower pipe";
  final parameter Real fIngresso = if tubo.HydraulicCapacitance == HCtypes.Upstream then 0 else 1
    "Fraction of the head upstream of the pipe: the pressure state of the pipe sees the same head as in ThermoPower";
  final parameter Integer posizioneCapacita = if tubo.HydraulicCapacitance == HCtypes.Upstream then 2 else 1
    "1: head all upstream, 2: all downstream; structural, so that a zero share is not an equation (Dymola would
    differentiate it, and setSat_p with it, in the index reduction when the pressure state is fixed by a boundary, MT-25)"
    annotation (Evaluate=true);
protected
  final parameter Integer N = tubo.N "Number of nodes of the pipe";
  final parameter Modelica.Units.SI.Length dr[3] = (r_b - r_a)/(N - 1) "Vector of one volume, inlet to outlet";
  final parameter Modelica.Units.SI.Position r_vol[N - 1, 3] = {r_a + (j - 0.5)*dr for j in 1:N - 1}
    "Midpoints of the volumes";
  constant Modelica.Units.SI.Pressure pc = Medium.fluidConstants[1].criticalPressure "Critical pressure";

  function densitaMediaVolume
    "Average density of a volume between two nodes, replicated from ThermoPower 3.2 Flow1DFV2ph (MT-13)"
    input Modelica.Units.SI.SpecificEnthalpy h1 "Enthalpy at the left node";
    input Modelica.Units.SI.SpecificEnthalpy h2 "Enthalpy at the right node";
    input Modelica.Units.SI.Density rho1 "Density at the left node";
    input Modelica.Units.SI.Density rho2 "Density at the right node";
    input Modelica.Units.SI.SpecificEnthalpy hl "Saturated liquid enthalpy";
    input Modelica.Units.SI.SpecificEnthalpy hv "Saturated vapour enthalpy";
    input Modelica.Units.SI.Density rhol "Saturated liquid density";
    input Modelica.Units.SI.Density rhov "Saturated vapour density";
    input Modelica.Units.SI.Pressure p "Pressure";
    input Modelica.Units.SI.Pressure pc "Critical pressure";
    input Boolean primoEsterno "First volume with avoidInletEnthalpyDerivative: density of the right node";
    output Modelica.Units.SI.Density rhobar "Average density";
  protected
    constant Modelica.Units.SI.Pressure pzero = 10 "Small deltap, as in ThermoPower";
    constant Modelica.Units.SI.SpecificEnthalpy hzero = 1e-3 "Small deltah, as in ThermoPower";
    Real AA = (hv - hl)/(1/rhov - 1/rhol);
  algorithm
    if primoEsterno then
      rhobar := rho2;
    elseif (h1 < hl and h2 < hl) or (h1 > hv and h2 > hv) or p >= (pc - pzero) or abs(h2 - h1) < hzero then
      rhobar := (rho1 + rho2)/2;
    elseif h1 >= hl and h1 <= hv and h2 >= hl and h2 <= hv then
      rhobar := AA*log(rho1/rho2)/(h2 - h1);
    elseif h1 < hl and h2 >= hl and h2 <= hv then
      rhobar := ((rho1 + rhol)*(hl - h1)/2 + AA*log(rhol/rho2))/(h2 - h1);
    elseif h1 >= hl and h1 <= hv and h2 > hv then
      rhobar := (AA*log(rho1/rhov) + (rhov + rho2)*(h2 - hv)/2)/(h2 - h1);
    elseif h1 < hl and h2 > hv then
      rhobar := ((rho1 + rhol)*(hl - h1)/2 + AA*log(rhol/rhov) + (rhov + rho2)*(h2 - hv)/2)/(h2 - h1);
    elseif h1 >= hl and h1 <= hv and h2 < hl then
      rhobar := (AA*log(rho1/rhol) + (rhol + rho2)*(h2 - hl)/2)/(h2 - h1);
    elseif h1 > hv and h2 < hl then
      rhobar := ((rho1 + rhov)*(hv - h1)/2 + AA*log(rhov/rhol) + (rhol + rho2)*(h2 - hl)/2)/(h2 - h1);
    else
      rhobar := ((rho1 + rhov)*(hv - h1)/2 + AA*log(rhov/rho2))/(h2 - h1);
    end if;
    annotation (smoothOrder=0);
  end densitaMediaVolume;
equation
  for j in 1:N - 1 loop
    rhobar[j] = noEvent(densitaMediaVolume(tubo.h[j], tubo.h[j + 1], tubo.rho[j], tubo.rho[j + 1], tubo.hl, tubo.hv,
      tubo.rhol, tubo.rhov, tubo.p, pc, tubo.avoidInletEnthalpyDerivative and j == 1));
  end for;
  Dpstat = -sum(rhobar[j]*SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, r_vol[j, :])*dr for j in 1:N - 1);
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
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name"),
      Ellipse(extent={{-70,30},{-58,18}}, lineColor={255,255,255}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{-30,34},{-18,22}}, lineColor={255,255,255}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{15,30},{27,18}}, lineColor={255,255,255}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{40,-14},{52,-26}}, lineColor={255,255,255}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{65,32},{77,20}}, lineColor={255,255,255}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Ellipse(extent={{-45,-14},{-33,-26}}, lineColor={255,255,255}, fillColor={255,255,255}, fillPattern=FillPattern.Solid)}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Text(extent={{-98,-40},{98,-53}}, textColor={0,0,0}, textString="ThermoPower pipe unchanged, with H = 0"),
      Text(extent={{-98,-57},{98,-70}}, textColor={0,0,0}, textString="static head of g_eff(r) in series (TP-D-08)")}),
    Documentation(info="<html>
<p>Ship version of <code>ThermoPower.Water.Flow1DFV2ph</code> (MT-12), built as <code>ShipFlow1DFV</code> (TP-D-08):
the ThermoPower pipe is used <b>unchanged</b> with <code>H = 0</code> and the static head of the effective gravity of
<code>outer SeaCore.Environment.ShipMotion nave</code> is added in series by two <code>StaticHead</code> elements:</p>
<p>Dpstat = &minus;&Sigma;<sub>j</sub> &rho;&#772;<sub>j</sub> g<sub>eff</sub>(r<sub>j</sub>)&middot;&Delta;r.</p>
<p>&rho;&#772;<sub>j</sub> must be the average density that ThermoPower uses in its own static head
(g&middot;l&middot;dzdx&middot;&Sigma;&rho;&#772;<sub>j</sub>), but in <code>Flow1DFV2ph</code> it is protected. The function
<code>densitaMediaVolume</code> therefore <b>replicates</b> its computation (MT-13): average of the nodes in single phase,
<code>AA&middot;log</code> integral in two phase with AA = (h<sub>v</sub> &minus; h<sub>l</sub>)/(1/&rho;<sub>v</sub> &minus;
1/&rho;<sub>l</sub>), mixed formulas across the saturation lines, the density of node 2 for the first volume when
<code>avoidInletEnthalpyDerivative = true</code>. With the ship at rest the equations are those of
<code>Flow1DFV2ph</code> with <code>H = (r_b - r_a)[3]</code>, which <code>TestShipPipe2phRest</code> checks.</p>
<p><code>Flow1DFV2ph</code> has its pressure state at the inlet (<code>Upstream</code>) or at the outlet (otherwise): the
head is put downstream or upstream of the pipe accordingly, so the pressure state sees the same head as in ThermoPower.
The positions are a straight line from r_a to r_b (A-TH-07); the pipe length may be longer (helical tubes).</p>
</html>"));
end ShipFlow1DFV2ph;
