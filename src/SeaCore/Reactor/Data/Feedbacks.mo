within SeaCore.Reactor.Data;
record Feedbacks "Reactivity feedback coefficients (typical PWR values, open literature)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;
  parameter Real alpha_D(unit="1/K") = -2.5e-5 "Doppler coefficient (typical -1..-4 pcm/K)";
  parameter Real alpha_M(unit="1/K") = -2.0e-4 "Moderator coefficient (typical -10..-40 pcm/K hot)";
  parameter SI.Temperature Tf_rif = 568.15 + 350 "Reference mean fuel temperature";
  parameter Boolean dopplerRadice = false
    "true: Doppler proportional to sqrt(Tf) (resonance broadening), with slope alpha_D at Tf_rif; false: linear";
  parameter SI.Temperature Tm_rif = 568.15 "Reference mean moderator temperature";
end Feedbacks;
