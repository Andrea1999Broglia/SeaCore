within SeaCore.Propulsion.Components;
model Propeller "Fixed-pitch B-series propeller: torque on the shaft and thrust on the hull (wake and thrust deduction)"
  import Modelica.Units.SI;
  parameter SeaCore.Propulsion.Data.NavalShip dn = SeaCore.Propulsion.Data.NavalShip() "Ship data";
  parameter SI.Density rho = 1025 "Sea-water density";

  Modelica.Mechanics.Rotational.Interfaces.Flange_a asse "Shaft (from the motor)";
  Modelica.Mechanics.Translational.Interfaces.Flange_b scafo "Thrust bearing (towards the hull)";

  SI.AngularVelocity w = der(asse.phi) "Shaft speed";
  Real n(unit="1/s") = w/(2*Modelica.Constants.pi) "Revolutions per second";
  SI.Velocity v = der(scafo.s) "Ship speed";
  SI.Velocity Va = (1 - dn.w_scia)*v "Advance speed at the propeller";
  SI.Force T "Propeller thrust";
  SI.Torque Q "Absorbed torque";
  Real J(unit="1") = Va/(noEvent(if abs(n) > 1e-3 then n else 1e-3)*dn.D) "Advance coefficient (diagnostic)";
  SI.Power P_asse = Q*w "Shaft power";
  SI.Power P_spinta = T*Va "Thrust power";

equation
  (T, Q) = SeaCore.Propulsion.Components.propeller4Q(n, Va, rho, dn.D, dn.PD, dn.EAR, dn.Z,
    alfaT=dn.alfaT_inversa, alfaQ=dn.alfaQ_inversa);
  asse.tau = Q;
  scafo.f = -(1 - dn.t_deduzione)*T;
end Propeller;
