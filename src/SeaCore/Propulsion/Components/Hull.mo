within SeaCore.Propulsion.Components;
model Hull "Ship advance: mass (with added mass) and resistance R = k v|v|"
  import Modelica.Units.SI;
  parameter SeaCore.Propulsion.Data.NavalShip dn = SeaCore.Propulsion.Data.NavalShip() "Ship data";
  parameter SI.Velocity v_start = 0 "Initial speed";

  Modelica.Mechanics.Translational.Interfaces.Flange_a flange "Thrust bearing";
  Modelica.Mechanics.Translational.Components.Mass massa(m=dn.m_nave*(1 + dn.m_aggiunta_rel), v(start=v_start, fixed=true),
    s(start=0, fixed=true));
  SI.Velocity v = massa.v "Speed";
  Real v_nodi(unit="1") = v/0.514444 "Speed in knots";
  SI.Position s = massa.s "Distance travelled";
  SI.Force R = dn.k_resistenza*v*abs(v) "Resistance to motion";
  Modelica.Mechanics.Translational.Sources.Force resistenza "Applies -R to the mass";

equation
  connect(flange, massa.flange_a);
  connect(resistenza.flange, massa.flange_b);
  resistenza.f = -R;
end Hull;
