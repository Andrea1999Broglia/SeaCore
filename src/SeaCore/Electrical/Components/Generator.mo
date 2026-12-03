within SeaCore.Electrical.Components;
model Generator "Turbogenerator on the equivalent switchboard: ideal converter v = k w with loss resistance"
  import Modelica.Units.SI;
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid() "Grid data";

  Modelica.Mechanics.Rotational.Interfaces.Flange_a flange "Shaft (from the turbine)";
  Modelica.Electrical.Analog.Interfaces.PositivePin p "Switchboard, positive pole";
  Modelica.Electrical.Analog.Interfaces.NegativePin n "Switchboard, negative pole";

  Modelica.Electrical.Analog.Basic.RotationalEMF emf(k=dr.k_EMF) "v = k w, torque = k i";
  Modelica.Electrical.Analog.Basic.Resistor perdite(R=dr.R_generatore) "Losses (efficiency at full power)";
  Modelica.Mechanics.Rotational.Components.Fixed statore;

  SI.Power P_meccanica = flange.tau*der(flange.phi) "Mechanical power received";
  SI.Power P_elettrica = (p.v - n.v)*(-p.i) "Electrical power delivered to the switchboard";
  SI.Frequency f = der(flange.phi)/(2*Modelica.Constants.pi) "Frequency (2 poles)";

equation
  connect(flange, emf.flange);
  connect(emf.support, statore.flange);
  connect(emf.p, perdite.p);
  connect(perdite.n, p);
  connect(emf.n, n);

  annotation (Documentation(info="<html>
<p>Active-power balance: P_mechanical = P_electrical + R i^2. The switchboard voltage is proportional to the
speed (hence to the frequency): generators in parallel stay synchronised, with a stiffness given by R.
The rotor inertia must be placed on the shaft (<code>Rotational.Components.Inertia</code>).</p>
</html>"));
end Generator;
