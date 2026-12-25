within;
package SeaCoreTP "SeaCore on ThermoPower 3.2 and TANDEM: ThermoPower and TANDEM components changed only for the ship's effective gravity and for compatibility with SeaCore"
  extends Modelica.Icons.Package;

  annotation (uses(Modelica(version="4.0.0"), ThermoPower(version="3.2")),
    Documentation(info="<html>
<p>Parallel package next to SeaCore. Components are taken from ThermoPower 3.2 (as distributed with
TANDEM v1.1) and from TANDEM, and changed only for the effective gravity of the ship and for compatibility with the
SeaCore design point and interfaces; the ship components (ship motion, propulsion, grid, controls) come from SeaCore,
which must be loaded too. Design choices and assumptions: <code>docs/SEACORETP.md</code>.</p>
<p>Models of this package use <code>inner ThermoPower.System system</code>: the MSL fluid components that need
<code>outer Modelica.Fluid.System system</code> cannot be used in the same scope (A-TP-ARC-04).</p>
</html>"));
end SeaCoreTP;
