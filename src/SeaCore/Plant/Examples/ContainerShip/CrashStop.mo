within SeaCore.Plant.Examples.ContainerShip;
model CrashStop "Container ship (1 shaft, 2 motors in tandem): complete ship: from full ahead to 70 % astern in 120 s (at 1500 s), slower reversal as on merchant ships (R-CS-3)"
  extends SeaCore.Plant.Examples.CrashStop(impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true),
    telegrafo(table=[0, 1; 1500, 1; 1620, -0.7; 2400, -0.7]));
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=0.5));
end CrashStop;
