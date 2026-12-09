within SeaCore.Plant.Examples.ContainerShip;
model SteadyState "Container ship (1 shaft, 2 motors in tandem): complete ship at its design speed: settling and holding of the steady state"
  extends Modelica.Icons.Example;
  SeaCore.Plant.LoopPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    scram_manuale=false, w_asse_rif=impianto.dn.w_nom);
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=1));
end SteadyState;
