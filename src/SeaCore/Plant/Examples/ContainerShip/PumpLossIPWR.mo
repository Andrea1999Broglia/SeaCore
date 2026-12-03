within SeaCore.Plant.Examples.ContainerShip;
model PumpLossIPWR "Container ship (1 shaft, 2 motors in tandem): iPWR: loss of 1 of the 4 canned-motor pumps at 1500 s (sector 2)"
  extends SeaCore.Plant.Examples.PumpLossIPWR(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true));
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=0.5));
end PumpLossIPWR;
