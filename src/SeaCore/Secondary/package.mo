within SeaCore;
package Secondary "Secondary circuit (Rankine cycle): turbines of the turbogenerators, separator, condenser, feedwater"
  extends Modelica.Icons.Package;

  annotation (Documentation(info="<html>
<p>Turbo-electric layout (docs/ASSUMPTIONS.md): the steam of the two SGs feeds the turbines of 2 turbogenerators.
Each turbine has a high-pressure (HP) section, a moisture separator and a low-pressure (LP) section with an
extraction to the deaerator; the steam at the HP exhaust also feeds a surface feedwater heater. Saturated steam in the
reference, superheated steam in the iPWR (Dati.SecondarioIPWR).</p>
</html>"));
end Secondary;
