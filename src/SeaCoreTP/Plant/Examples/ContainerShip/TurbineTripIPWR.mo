within SeaCoreTP.Plant.Examples.ContainerShip;
model TurbineTripIPWR "Container ship with the SeaCoreTP iPWR (1 shaft, 2 motors in tandem): iPWR: trip of TG 1 at 1500 s: TG 2 takes the whole load, the steam of SG 1 goes to the bypass"
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    scram_manuale=false, w_asse_rif=impianto.dn.w_nom,
    t_scatto_TG={1500, 1e9});
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=0.5));
end TurbineTripIPWR;
