within SeaCoreTP.Plant.Examples.ContainerShip;
model SteadyStateIPWR "Container ship with the SeaCoreTP iPWR at its design speed: settling and holding of the steady state (as SeaCore.Plant.Examples.ContainerShip.SteadyStateIPWR)"
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    usaPRHRS=false, scram_manuale=false, w_asse_rif=impianto.dn.w_nom);
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=1));
end SteadyStateIPWR;
