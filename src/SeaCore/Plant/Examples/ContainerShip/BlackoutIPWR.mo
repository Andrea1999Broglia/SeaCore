within SeaCore.Plant.Examples.ContainerShip;
model BlackoutIPWR "Container ship (1 shaft, 2 motors in tandem): iPWR: trip of both TGs at 1500 s without scram: emergency on the diesel, reactor at power on the bypass"
  extends SeaCore.Plant.Examples.BlackoutIPWR(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true));
  annotation (experiment(StartTime=0, StopTime=2700, Tolerance=1e-6, Interval=0.5));
end BlackoutIPWR;
