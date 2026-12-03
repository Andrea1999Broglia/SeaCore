within SeaCore.Plant.Examples.ContainerShip;
model SteadyState "Container ship (1 shaft, 2 motors in tandem): complete ship at its design speed: settling and holding of the steady state"
  extends SeaCore.Plant.Examples.SteadyState(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true));
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=1));
end SteadyState;
