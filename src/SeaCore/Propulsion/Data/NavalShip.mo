within SeaCore.Propulsion.Data;
record NavalShip "Turbo-electric surface ship with 2 shafts (docs/ASSUMPTIONS.md; assumptions from open literature)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;

  // Arrangement (also the base record of ContainerShip, which modifies the values)
  parameter Integer nAssi(min=1, max=2) = 2
    "Number of shafts: 2 (one motor per shaft) or 1 (the two propulsion motors in tandem on the same shaft)"
    annotation (Evaluate=true);
  final parameter Integer nMotoriAsse = div(2, nAssi) "Propulsion motors per shaft";
  parameter SI.Velocity v_nom = 25*0.514444 "Design speed (initial speed of the plant models)";
  parameter SI.Power P_hotel = 6e6 "Hotel loads of the ship";
  parameter SI.Power P_resistenza_quadro = 0
    "Maximum power of the switchboard braking resistor (load bank driven by the frequency, against load rejections); 0: none"
    annotation (Evaluate=true);
  parameter SI.Frequency f_resistenza_inizio = 61 "Frequency at which the switchboard braking resistor starts to absorb";
  parameter SI.Frequency f_resistenza_fine = 63 "Frequency at which the switchboard braking resistor absorbs its maximum power";

  // Hull
  parameter SI.Mass m_nave = 22e6 "Displacement (22 000 t)";
  parameter Real m_aggiunta_rel(unit="1") = 0.05 "Added mass in surge / displacement";
  parameter SI.Length L = 200 "Length (to refer the stopping distance)";
  parameter Real k_resistenza(unit="N.s2/m2") = 14090
    "Resistance R = k v|v|: 2.33 MN at 25 knots, consistent with 2 x 22.9 MW at the shafts and the propellers below";
  parameter Real w_scia(unit="1") = 0.10 "Wake fraction (twin screw)";
  parameter Real t_deduzione(unit="1") = 0.12 "Thrust deduction fraction";

  // Propellers (Wageningen B-series)
  parameter SI.Diameter D = 5.5 "Diameter";
  parameter Real PD(unit="1") = 1.2 "Pitch/diameter ratio";
  parameter Real EAR(unit="1") = 0.8 "Expanded area ratio";
  parameter Integer Z = 5 "Number of blades";
  parameter Real alfaT_inversa(unit="1") = 0.65 "Thrust in reverse rotation / direct thrust (assumption)";
  parameter Real alfaQ_inversa(unit="1") = 0.75 "Torque in reverse rotation / direct torque (assumption)";

  // Shaft lines and motors
  parameter SI.AngularVelocity w_nom = 150*2*Modelica.Constants.pi/60 "Nominal shaft speed (150 rpm)";
  parameter SI.Power P_asse = 22.9e6 "Shaft power at the design speed (per shaft)";
  parameter SI.Power P_motore = 25e6 "Maximum power of a propulsion motor";
  parameter Real tau_max_rel(unit="1") = 1.2 "Maximum torque / nominal torque";
  parameter SI.Inertia J_asse = 5e4 "Inertia of a shaft line: propeller (entrained water included), shaft and motor rotors";
  parameter Real eta_motore(unit="1") = 0.95 "Efficiency of motor and converter";
  final parameter SI.Torque tau_nom = P_asse/(nMotoriAsse*w_nom) "Nominal torque of a motor";
end NavalShip;
