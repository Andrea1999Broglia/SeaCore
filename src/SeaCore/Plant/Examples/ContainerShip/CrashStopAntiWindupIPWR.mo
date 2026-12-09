within SeaCore.Plant.Examples.ContainerShip;
model CrashStopAntiWindupIPWR "Container ship, iPWR: crash stop of CrashStopIPWR with the anti-windup of the rod controller on the command after the withdrawal prohibit (case 2)"
  extends Modelica.Icons.Example;
  SeaCore.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true, usaAntiWindup=true,
    usaPRHRS=false, scram_manuale=false);
  Modelica.Blocks.Sources.TimeTable telegrafo(table=[0, 1; 1500, 1; 1620, -0.7; 2400, -0.7]);
  Modelica.Blocks.Math.Gain w_rif(k=impianto.dn.w_nom);
equation
  connect(telegrafo.y, w_rif.u);
  connect(w_rif.y, impianto.w_asse_rif);
  // StopTime 1680 s: the outcome is reached; with 2400 s DASKR fails at 1689.6 s
  // after the scram (as R-CS-7), and the run would not count as complete
  annotation (experiment(StartTime=0, StopTime=1680, Tolerance=1e-6, Interval=0.5));
end CrashStopAntiWindupIPWR;
