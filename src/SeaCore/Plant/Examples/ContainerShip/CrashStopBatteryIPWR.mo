within SeaCore.Plant.Examples.ContainerShip;
model CrashStopBatteryIPWR "Container ship, iPWR: crash stop of CrashStopIPWR with a battery levelling the load of the TGs (mitigation case, A-EL-05, A-CTL-20)"
  extends SeaCore.Plant.Examples.CrashStopIPWR(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true, usaBatteria=true),
    telegrafo(table=[0, 1; 1500, 1; 1620, -0.7; 2400, -0.7]));
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=0.5));
end CrashStopBatteryIPWR;
