within SeaCore.Plant.Examples;
model LoadChangeIPWR "iPWR: from full ahead to half power (ramp of 300 s from 1500 s) and back (from 3000 s)"
  extends Modelica.Icons.Example;
  SeaCore.Plant.IPWRShip impianto(usaPRHRS=false, scram_manuale=false);
  // Shaft power proportional to n^3: half power with n = 0.794 n_nom
  Modelica.Blocks.Sources.TimeTable telegrafo(table=[0, 1; 1500, 1; 1800, 0.794; 3000, 0.794; 3300, 1; 4800, 1])
    "Relative shaft speed";
  Modelica.Blocks.Math.Gain w_rif(k=impianto.dn.w_nom);
equation
  connect(telegrafo.y, w_rif.u);
  connect(w_rif.y, impianto.w_asse_rif);
  annotation (experiment(StartTime=0, StopTime=4800, Tolerance=1e-6, Interval=1));
end LoadChangeIPWR;
