within SeaCore.Propulsion.Data;
record Ship "Turbo-electric ship: arrangement, hull, propellers, shaft lines and motors (default values: the container ship of ContainerShip)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;

  // Arrangement
  parameter Integer nAssi(min=1, max=2) = 1
    "Number of shafts: 2 (one motor per shaft) or 1 (the two propulsion motors in tandem on the same shaft)"
    annotation (Evaluate=true);
  final parameter Integer nMotoriAsse = div(2, nAssi) "Propulsion motors per shaft";
  parameter SI.Velocity v_nom = 13.1053 "Design speed (initial speed of the plant models; 25.47 knots)";
  parameter SI.Power P_hotel = 2.5e6 "Hotel loads of the ship";
  parameter SI.Power P_resistenza_quadro = 10e6
    "Maximum power of the switchboard braking resistor (load bank driven by the frequency, against load rejections); 0: none"
    annotation (Evaluate=true);
  parameter SI.Frequency f_resistenza_inizio = 61 "Frequency at which the switchboard braking resistor starts to absorb";
  parameter SI.Frequency f_resistenza_fine = 63 "Frequency at which the switchboard braking resistor absorbs its maximum power";

  // Hull
  parameter SI.Mass m_nave = 89.07e6 "Displacement (89 070 t)";
  parameter Real m_aggiunta_rel(unit="1") = 0.05 "Added mass in surge / displacement";
  parameter SI.Length L = 272.9 "Length (to refer the stopping distance)";
  parameter Real k_resistenza(unit="N.s2/m2") = 14414 "Resistance R = k v|v|";
  parameter Real w_scia(unit="1") = 0.2216 "Wake fraction";
  parameter Real t_deduzione(unit="1") = 0.2160 "Thrust deduction fraction";

  // Propellers (Wageningen B-series)
  parameter SI.Diameter D = 9.373 "Diameter";
  parameter Real PD(unit="1") = 0.9825 "Pitch/diameter ratio";
  parameter Real EAR(unit="1") = 0.8 "Expanded area ratio";
  parameter Integer Z = 5 "Number of blades";
  parameter Real alfaT_inversa(unit="1") = 0.65 "Thrust in reverse rotation / direct thrust (assumption)";
  parameter Real alfaQ_inversa(unit="1") = 0.75 "Torque in reverse rotation / direct torque (assumption)";

  // Shaft lines and motors
  parameter SI.AngularVelocity w_nom = 91.4*2*Modelica.Constants.pi/60 "Nominal shaft speed (91.4 rpm)";
  parameter SI.Power P_asse = 49.1e6 "Shaft power at the design speed (per shaft)";
  parameter SI.Power P_motore = 27e6 "Maximum power of a propulsion motor";
  parameter Real tau_max_rel(unit="1") = 1.2 "Maximum torque / nominal torque";
  parameter SI.Inertia J_asse = 7.2e5 "Inertia of a shaft line: propeller (entrained water included), shaft and motor rotors";
  parameter Real eta_motore(unit="1") = 0.95 "Efficiency of motor and converter";
  final parameter SI.Torque tau_nom = P_asse/(nMotoriAsse*w_nom) "Nominal torque of a motor";
end Ship;
