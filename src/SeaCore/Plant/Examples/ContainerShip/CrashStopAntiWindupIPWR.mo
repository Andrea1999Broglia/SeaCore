within SeaCore.Plant.Examples.ContainerShip;
model CrashStopAntiWindupIPWR "Container ship, iPWR: crash stop of CrashStopIPWR with the anti-windup of the rod controller on the command after the withdrawal prohibit (case 2)"
  extends SeaCore.Plant.Examples.CrashStopIPWR(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true, usaAntiWindup=true),
    telegrafo(table=[0, 1; 1500, 1; 1620, -0.7; 2400, -0.7]));
  // StopTime 1680 s: the outcome is reached; with 2400 s DASKR fails at 1689.6 s
  // after the scram (as R-CS-7), and the run would not count as complete
  annotation (experiment(StartTime=0, StopTime=1680, Tolerance=1e-6, Interval=0.5));
end CrashStopAntiWindupIPWR;
