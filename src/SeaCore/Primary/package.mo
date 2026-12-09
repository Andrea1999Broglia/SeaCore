within SeaCore;
package Primary "Primary circuit: 2 loops with pump and steam generator, pressurizer, vessel"
  extends Modelica.Icons.Package;

  annotation (Documentation(info="<html>
<p>Architecture (docs/ASSUMPTIONS.md): 2 explicit loops, each with hot leg, U-tube steam generator,
pump and cold leg; vessel with inlet annulus, downcomer, lower plenum, core and
upper plenum; two-region pressurizer connected by the surge line to the hot leg of loop 1.
The integral primary of the iPWR is <code>IntegralPrimary</code>.</p>
<p>Positions are in the ship frame (x to the bow, y to port, z up, origin at the centre of rotation):
all pipes feel the ship motion, so the model containing them must declare
<code>inner SeaCore.Environment.ShipMotion nave</code> (and <code>inner Modelica.Fluid.System system</code>).</p>
</html>"));
end Primary;
