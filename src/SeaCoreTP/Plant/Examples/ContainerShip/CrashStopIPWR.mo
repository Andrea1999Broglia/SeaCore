within SeaCoreTP.Plant.Examples.ContainerShip;
model CrashStopIPWR "Container ship with the SeaCoreTP iPWR (1 shaft, 2 motors in tandem): iPWR: complete ship: from full ahead to 70 % astern in 120 s (at 1500 s), slower reversal as on merchant ships (R-CS-3)"
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    usaPRHRS=false, scram_manuale=false);
  Modelica.Blocks.Sources.TimeTable telegrafo(table=[0, 1; 1500, 1; 1620, -0.7; 2400, -0.7]);
  Modelica.Blocks.Math.Gain w_rif(k=impianto.dn.w_nom);
equation
  connect(telegrafo.y, w_rif.u);
  connect(w_rif.y, impianto.w_asse_rif);
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=0.5));
end CrashStopIPWR;
