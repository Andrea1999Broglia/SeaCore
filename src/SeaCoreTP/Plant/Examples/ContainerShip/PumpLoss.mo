within SeaCoreTP.Plant.Examples.ContainerShip;
model PumpLoss "Container ship with the SeaCoreTP two-loop PWR (1 shaft, 2 motors in tandem): loss of the primary pump of loop 2 at 1500 s: low-flow scram and emergency sequence"
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.LoopPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    scram_manuale=false, w_asse_rif=impianto.dn.w_nom,
    t_perdita_pompa={1e9, 1500});
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-8, Interval=0.5));
end PumpLoss;
