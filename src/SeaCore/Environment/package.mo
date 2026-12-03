within SeaCore;
package Environment "Ship motion and effective acceleration field (ship frame)"
  extends Modelica.Icons.Package;

  annotation (Documentation(info="<html>
<p>Frame fixed to the ship: x towards the bow, y to port (left), z upwards;
origin at the centre of rotation. The positions of the components (e.g. <code>r_a</code>, <code>r_b</code>)
are expressed in this frame.</p>
<p>The effective gravitational acceleration at a point r of the ship is
<code>gEff(r) = g0 - dw x r - w x (w x r)</code>, where <code>g0</code> is the gravity
seen by the ship minus the acceleration of the origin (heave), <code>w</code> and <code>dw</code>
the angular velocity and acceleration. It is affine in r.</p>
</html>"));
end Environment;
