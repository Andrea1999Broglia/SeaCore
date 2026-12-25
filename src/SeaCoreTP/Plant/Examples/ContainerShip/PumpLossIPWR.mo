within SeaCoreTP.Plant.Examples.ContainerShip;
model PumpLossIPWR "Container ship with the SeaCoreTP iPWR (1 shaft, 2 motors in tandem): iPWR: loss of 1 of the 4 canned-motor pumps at 1500 s (sector 2)"
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    scram_manuale=false, w_asse_rif=impianto.dn.w_nom,
    t_perdita_pompa={1e9, 1e9, 1e9, 1500});
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=0.5));
end PumpLossIPWR;
