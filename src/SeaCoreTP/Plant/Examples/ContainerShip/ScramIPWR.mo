within SeaCoreTP.Plant.Examples.ContainerShip;
model ScramIPWR "Container ship with the SeaCoreTP iPWR (1 shaft, 2 motors in tandem): iPWR: manual scram at 1500 s: turbine trip, decay heat removal (PRHRS) after the isolation, emergency diesel"
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    w_asse_rif=impianto.dn.w_nom);
  Modelica.Blocks.Sources.BooleanStep scram(startTime=1500);
equation
  connect(scram.y, impianto.scram_manuale);
  // StopTime 3000 s (1500 s after the scram): in the two-loop plant the feedwater flow falls below
  // m_flow_small of the heater tubes (0.42 kg/s) at about 3050 s and the solver stops (R-CS-7, A-NUM-17); same end for both plants
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=0.5));
end ScramIPWR;
