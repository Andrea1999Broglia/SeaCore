within SeaCore.Plant.Examples.ContainerShip;
model LoadChangeIPWR "Container ship (1 shaft, 2 motors in tandem): iPWR: from full ahead to half power (ramp of 300 s from 1500 s) and back from 2400 s (plateau shortened to 600 s, C-07)"
  extends SeaCore.Plant.Examples.LoadChangeIPWR(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true),
    telegrafo(table=[0, 1; 1500, 1; 1800, 0.794; 2400, 0.794; 2700, 1; 4200, 1]));
  // Return at 2400 s instead of 3000 s: in the iPWR the surge flow of the pressurizer decays towards zero on the
  // half-load plateau and the solver slows down (C-07: plate friction not smooth at zero flow); same timing for both plants
  annotation (experiment(StartTime=0, StopTime=4200, Tolerance=1e-6, Interval=1));
end LoadChangeIPWR;
