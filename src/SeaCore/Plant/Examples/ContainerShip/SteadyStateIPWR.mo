within SeaCore.Plant.Examples.ContainerShip;
model SteadyStateIPWR "Container ship (1 shaft, 2 motors in tandem): complete ship with the iPWR at its design speed: settling and holding of the steady state"
  extends SeaCore.Plant.Examples.SteadyStateIPWR(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true));
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=1));
end SteadyStateIPWR;
