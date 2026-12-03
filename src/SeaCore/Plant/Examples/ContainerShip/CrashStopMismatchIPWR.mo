within SeaCore.Plant.Examples.ContainerShip;
model CrashStopMismatchIPWR "Container ship, iPWR: crash stop of CrashStopIPWR with the anti-windup and the power-mismatch channel of the rod controller (fallback of case 2)"
  extends SeaCore.Plant.Examples.CrashStopIPWR(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true, usaAntiWindup=true,
      usaMismatch=true),
    telegrafo(table=[0, 1; 1500, 1; 1620, -0.7; 2400, -0.7]));
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=0.5));
end CrashStopMismatchIPWR;
