within SeaCoreTP.Plant.Examples.ContainerShip;
model LoadChangeIPWR "Container ship with the SeaCoreTP iPWR (1 shaft, 2 motors in tandem): iPWR: from full ahead to half power (ramp of 300 s from 1500 s) and back from 2400 s (plateau shortened to 600 s, C-07)"
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    usaPRHRS=false, scram_manuale=false);
  // Shaft power proportional to n^3: half power with n = 0.794 n_nom
  Modelica.Blocks.Sources.TimeTable telegrafo(table=[0, 1; 1500, 1; 1800, 0.794; 2400, 0.794; 2700, 1; 4200, 1])
    "Relative shaft speed";
  Modelica.Blocks.Math.Gain w_rif(k=impianto.dn.w_nom);
equation
  connect(telegrafo.y, w_rif.u);
  connect(w_rif.y, impianto.w_asse_rif);
  // Return at 2400 s, after a plateau of 600 s: in the iPWR the surge flow of the pressurizer decays towards zero on the
  // half-load plateau and the solver slows down (C-07: plate friction not smooth at zero flow); same timing for both plants
  annotation (experiment(StartTime=0, StopTime=4200, Tolerance=1e-6, Interval=1));
end LoadChangeIPWR;
