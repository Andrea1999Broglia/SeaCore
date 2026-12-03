within SeaCore.Plant.Examples.ContainerShip;
model Scram "Container ship (1 shaft, 2 motors in tandem): manual scram at 1500 s: turbine trip, decay heat to the condenser through the bypass, emergency diesel"
  extends SeaCore.Plant.Examples.Scram(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true));
  // StopTime 3000 s (1500 s after the scram) instead of 3300 s: in the two-loop plant the feedwater flow falls below
  // m_flow_small of the heater tubes (0.42 kg/s) at about 3050 s and the solver stops (R-CS-7, A-NUM-17); same end for both plants
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=0.5));
end Scram;
