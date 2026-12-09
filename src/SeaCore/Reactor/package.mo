within SeaCore;
package Reactor "Marine PWR reactor: neutronics, core thermal model, control rods and protections"
  extends Modelica.Icons.Package;

  annotation (Documentation(info="<html>
<p>Normalised quantities: <code>n</code> is the fission power relative to the nominal one
(n = 1 at nominal power). Reactivity is dimensionless (Δk/k); 1 pcm = 1e-5.</p>
<p>The default values of the records in <code>Data</code> describe a generic marine PWR
with values from the open literature: each parameter gives its source or assumption.</p>
</html>"));
end Reactor;
