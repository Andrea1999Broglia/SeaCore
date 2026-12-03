within SeaCore;
package Electrical "Quasi-stationary ship grid: turbogenerators, main switchboard, loads"
  extends Modelica.Icons.Package;

  annotation (Documentation(info="<html>
<p>Active-power balance model (decision of 2026-09-25). The main switchboard is represented with the
connectors of <code>Modelica.Electrical.Analog</code> as an equivalent bus in which the active power is v i and the
voltage is proportional to the speed of the turbogenerators (hence to the frequency): v = k w.
The generators are ideal electromechanical converters (<code>Modelica.Electrical.Analog.Basic.RotationalEMF</code>)
with a resistance representing the losses; generators in parallel stay synchronised as synchronous machines
on the same switchboard. Voltage, reactive power and electromagnetic transients are not represented.</p>
</html>"));
end Electrical;
