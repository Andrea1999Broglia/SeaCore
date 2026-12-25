within SeaCoreTP.Plant.Examples.ContainerShip;
model BlackoutIPWR "Container ship with the SeaCoreTP iPWR (1 shaft, 2 motors in tandem): iPWR: trip of both TGs at 1500 s without scram: emergency on the diesel, reactor at power on the bypass"
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    scram_manuale=false, w_asse_rif=impianto.dn.w_nom,
    t_scatto_TG={1500, 1500});
  annotation (experiment(StartTime=0, StopTime=2700, Tolerance=1e-6, Interval=0.5));
end BlackoutIPWR;
