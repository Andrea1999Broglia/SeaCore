within SeaCoreTP.ThermalHydraulics;
function PumpFlowSeaCore "SeaCore pump curve as a ThermoPower flow characteristic: head = H (H0 - (H0 - 1) x sqrt(x^2 + x_small^2)/sqrt(1 + x_small^2)), x = q/q_nom"
  extends ThermoPower.Functions.PumpCharacteristics.baseFlow;
  input Modelica.Units.SI.VolumeFlowRate q_nom "Nominal volume flow of a single pump";
  input Modelica.Units.SI.Height head_nom "Nominal head";
  input Real H0_rel(unit="1") = 1.25 "Shut-off head / nominal head (SeaCore H0_rel)";
  input Real x_small(unit="1") = 0.2
    "Regularisation of x|x|, in terms of the flow scaled to nominal speed: 0.2 gives at the windmilling speed of a stopped pump (about 5 % of nominal) the SeaCore regularisation nu_small = 0.01 (A-TP-PRI-05)";
protected
  Real x(unit="1") = q_flow/q_nom "Relative volume flow at nominal speed";
algorithm
  head := head_nom*(H0_rel - (H0_rel - 1)*x*sqrt(x^2 + x_small^2)/sqrt(1 + x_small^2));
  annotation (Documentation(info="<html>
<p>The head curve of <code>SeaCore.ThermalHydraulics.Pump</code> at nominal speed, dp = dp_nom (H0 - (H0 - 1) &nu;|&nu;|),
written as a replaceable ThermoPower flow characteristic (<code>PumpCharacteristics.baseFlow</code>) for
<code>ThermoPower.Water.PumpMech</code> (MT-08 in docs/SEACORETP.md, A-TP-PRI-02). With the ThermoPower affinity
laws, head = (n/n0)&sup2; f(q n0/n), it gives H0 (n/n0)&sup2; - (H0 - 1) &nu;|&nu;| as SeaCore: the head <b>rises</b> with reversed flow
(locked-rotor resistance), unlike the ThermoPower <code>quadraticFlow</code> through the same three points, which is even in q.</p>
<p>x|x| is regularised as x sqrt(x&sup2; + x_small&sup2;)/sqrt(1 + x_small&sup2;): the division keeps the nominal point exact
(x = 1 gives the nominal head) and the shut-off head is H0. Here x is the flow scaled to nominal speed, x = &nu; n0/n, so in
terms of &nu; the regularisation is x_small n/n0: it shrinks with the speed. SeaCore regularises &nu;|&nu;| with nu_small = 0.01
on &nu; itself; with x_small = 0.01 a stopped pump windmilling at 4.6 % of nominal speed had a curve with slope
0.25 &times; 4.6e-4 at zero flow, almost flat, and the solver stalled when the flow through it reversed in roll
(A-TP-PRI-05). x_small = 0.2 gives the SeaCore value at about 5 % of nominal speed; at nominal speed the curve departs from
the exact parabola by less than 0.5 % of the nominal head between zero and nominal flow.</p>
</html>"));
end PumpFlowSeaCore;
