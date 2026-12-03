within SeaCore.Plant.Examples.ContainerShip;
model PumpLoss "Container ship (1 shaft, 2 motors in tandem): loss of the primary pump of loop 2 at 1500 s: low-flow scram and emergency sequence"
  extends SeaCore.Plant.Examples.PumpLoss(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true));
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-8, Interval=0.5));
end PumpLoss;
