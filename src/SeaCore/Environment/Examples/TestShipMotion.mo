within SeaCore.Environment.Examples;
model TestShipMotion "Sinusoidal roll and pitch: effective gravity at two points of the ship"
  extends Modelica.Icons.Example;
  import Modelica.Units.SI;

  inner SeaCore.Environment.ShipMotion nave(
    rollio_amp=Modelica.Units.Conversions.from_deg(20), rollio_T=10,
    beccheggio_amp=Modelica.Units.Conversions.from_deg(5), beccheggio_T=7,
    sussulto_amp=1, sussulto_T=8);

  parameter SI.Position rP[3] = {5, 10, 3} "Off-axis point";
  SI.Acceleration gO[3] "Effective gravity at the origin";
  SI.Acceleration gP[3] "Effective gravity at rP";
  SI.Acceleration modulo_gO "Magnitude at O";

equation
  gO = SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, zeros(3));
  gP = SeaCore.Environment.gEff(nave.g0, nave.w, nave.dw, rP);
  modulo_gO = sqrt(gO*gO);

  annotation (experiment(StartTime=0, StopTime=30, Tolerance=1e-6, Interval=0.05));
end TestShipMotion;
