within SeaCoreTP.Plant.Examples.ContainerShip;
model CrashStopMismatchIPWR "Container ship with the SeaCoreTP iPWR: crash stop of CrashStopIPWR with the anti-windup and the power-mismatch channel of the rod controller (fallback of case 2; dual of the SeaCore scenario)"
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true, usaAntiWindup=true, usaMismatch=true,
    usaPRHRS=false, scram_manuale=false);
  Modelica.Blocks.Sources.TimeTable telegrafo(table=[0, 1; 1500, 1; 1620, -0.7; 2400, -0.7]);
  Modelica.Blocks.Math.Gain w_rif(k=impianto.dn.w_nom);
equation
  connect(telegrafo.y, w_rif.u);
  connect(w_rif.y, impianto.w_asse_rif);
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=0.5));
end CrashStopMismatchIPWR;
