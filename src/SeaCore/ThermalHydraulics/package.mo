within SeaCore;
package ThermalHydraulics "Fluid components with a vectorial, time-varying effective gravity"
  extends Modelica.Icons.Package;

  annotation (Documentation(info="<html>
<p>In Modelica.Fluid gravity (<code>system.g</code>) and elevations (<code>height_ab</code>) are
parameters: they cannot represent the motion of the ship. The components of this package use the
connectors <code>Modelica.Fluid.Interfaces.FluidPort_a/b</code> and the media of
<code>Modelica.Media</code>, but compute the gravitational term with
<code>SeaCore.Environment.gEff</code> (requires <code>inner Environment.ShipMotion nave</code>).</p>
</html>"));
end ThermalHydraulics;
