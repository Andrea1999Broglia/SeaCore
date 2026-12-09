within SeaCore.Plant.Examples.ContainerShip;
model SteadyStateIPWR "Container ship (1 shaft, 2 motors in tandem): complete ship with the iPWR at its design speed: settling and holding of the steady state"
  extends Modelica.Icons.Example;
  SeaCore.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    usaPRHRS=false, scram_manuale=false, w_asse_rif=impianto.dn.w_nom);
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=1));
end SteadyStateIPWR;
