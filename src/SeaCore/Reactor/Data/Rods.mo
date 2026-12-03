within SeaCore.Reactor.Data;
record Rods "Control rods (assumption)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;
  parameter Real W_tot(unit="1") = 0.08 "Total integral worth of the rods (8000 pcm; typical PWR 7..10%)";
  parameter Real v_max(unit="1/s") = 1/300 "Maximum normal speed (full stroke in 300 s)";
  parameter Real v_scram(unit="1/s") = 1/2.5 "Insertion speed on scram (full stroke in 2.5 s)";
  parameter SI.Time ritardo_scram = 0.2 "Delay between scram signal and start of the fall (release)";
  parameter Real banda(unit="1") = 0.005 "Proportional band of the positioner (avoids oscillations)";
end Rods;
