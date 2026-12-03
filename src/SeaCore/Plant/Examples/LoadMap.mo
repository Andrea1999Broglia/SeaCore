within SeaCore.Plant.Examples;
model LoadMap "Steady-state map: descending ladder of 10 shaft speeds, plateaus of 2400 s, xenon at equilibrium"
  extends Modelica.Icons.Example;
  // Levels of the relative shaft speed (propulsion power about proportional to x^3)
  parameter Real x[10] = {1.0, 0.95, 0.9, 0.85, 0.78, 0.7, 0.6, 0.5, 0.4, 0.28} "Relative shaft speeds";
  parameter Modelica.Units.SI.Time t_fine_plateau[10] = {3900, 6420, 8940, 11460, 13980, 16500, 19020, 21540, 24060, 26580}
    "End times of the plateaus (the steady-state values are taken in the last 200 s)";
  SeaCore.Plant.LoopPWRShip impianto(scram_manuale=false, primario(nocciolo(xenoQuasiStatico=true)));
  Modelica.Blocks.Sources.TimeTable telegrafo(table=[0, 1.0; 3900, 1.0; 4020, 0.95; 6420, 0.95; 6540, 0.9; 8940, 0.9; 9060, 0.85; 11460, 0.85; 11580, 0.78; 13980, 0.78; 14100, 0.7; 16500, 0.7; 16620, 0.6; 19020, 0.6; 19140, 0.5; 21540, 0.5; 21660, 0.4; 24060, 0.4; 24180, 0.28; 26580, 0.28])
    "1500 s of settling, then for each level a ramp of 120 s and a plateau of 2400 s (slow time constants of the steam cycle)";
  Modelica.Blocks.Math.Gain w_rif(k=impianto.dn.w_nom);
equation
  connect(telegrafo.y, w_rif.u);
  connect(w_rif.y, impianto.w_asse_rif);
  annotation (experiment(StartTime=0, StopTime=26580, Tolerance=1e-6, Interval=5));
end LoadMap;
