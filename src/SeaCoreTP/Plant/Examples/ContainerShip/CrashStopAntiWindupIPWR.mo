within SeaCoreTP.Plant.Examples.ContainerShip;
model CrashStopAntiWindupIPWR "Container ship with the SeaCoreTP iPWR: crash stop of CrashStopIPWR with the anti-windup of the rod controller on the command after the withdrawal prohibit (case 2; dual of the SeaCore scenario)"
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true, usaAntiWindup=true,
    usaPRHRS=false, scram_manuale=false);
  Modelica.Blocks.Sources.TimeTable telegrafo(table=[0, 1; 1500, 1; 1620, -0.7; 2400, -0.7]);
  Modelica.Blocks.Math.Gain w_rif(k=impianto.dn.w_nom);
equation
  connect(telegrafo.y, w_rif.u);
  connect(w_rif.y, impianto.w_asse_rif);
  // StopTime 1650 s: the outcome is reached; after the
  // scram DASKR stalls at 1655.5 s (as R-CS-7 in SeaCore, which stops at 1680 s for the same reason)
  annotation (experiment(StartTime=0, StopTime=1650, Tolerance=1e-6, Interval=0.5));
end CrashStopAntiWindupIPWR;
