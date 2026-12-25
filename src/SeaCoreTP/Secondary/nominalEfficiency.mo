within SeaCoreTP.Secondary;
function nominalEfficiency
  "Isentropic efficiency of a SeaCore turbine section at its nominal point (Baumann at the nominal wetness), for the constant efficiency of the ThermoPower turbine (TP-D-16)"
  extends Modelica.Icons.Function;
  import Modelica.Units.SI;
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Medium";
  input SI.AbsolutePressure p_in "Nominal admission pressure";
  input SI.SpecificEnthalpy h_in "Nominal admission enthalpy";
  input SI.AbsolutePressure p_out "Nominal exhaust pressure";
  input Real eta_secco(unit="1") "Isentropic efficiency with dry steam (SeaCore)";
  input Real a_Baumann(unit="1") = 1 "Baumann coefficient (SeaCore)";
  output Real eta(unit="1") "Effective isentropic efficiency at the nominal point";
protected
  Medium.SaturationProperties sat_in = Medium.setSat_p(p_in);
  Medium.SaturationProperties sat_out = Medium.setSat_p(p_out);
  SI.SpecificEnthalpy h_is = Medium.isentropicEnthalpy(p_out, Medium.setState_phX(p_in, h_in, Medium.X_default));
  Real y_in = min(1, max(0, (Medium.dewEnthalpy(sat_in) - h_in)/(Medium.dewEnthalpy(sat_in) - Medium.bubbleEnthalpy(sat_in))));
  Real y_is = min(1, max(0, (Medium.dewEnthalpy(sat_out) - h_is)/(Medium.dewEnthalpy(sat_out) - Medium.bubbleEnthalpy(sat_out))));
algorithm
  eta := eta_secco*(1 - a_Baumann*(y_in + y_is)/2);
  annotation (Documentation(info="<html>
<p>The same Baumann law as <code>SeaCore.Secondary.Components.StodolaTurbine</code>,
&eta; = &eta;<sub>dry</sub> (1 &minus; a (y<sub>in</sub> + y<sub>is</sub>)/2), evaluated once at the nominal point: the
ThermoPower <code>SteamTurbineStodola</code> (unchanged, TP-D-16) takes it as its constant <code>eta_iso_nom</code>, so the
two turbines coincide at the nominal point and differ off design.</p>
</html>"));
end nominalEfficiency;
