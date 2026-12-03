within SeaCore.Propulsion.Examples;
model TestContainerShip
  "Container ship at its design speed with 1 shaft and 2 motors in tandem (ideal switchboard), then crash stop: from full ahead to 70 % astern in 120 s, slower reversal as on merchant ships (as in Plant.Examples.ContainerShip.CrashStop)"
  extends SeaCore.Propulsion.Examples.TestPropulsion(dn=SeaCore.Propulsion.Data.ContainerShip(), telegrafo(duration=120));
  annotation (experiment(StartTime=0, StopTime=1500, Tolerance=1e-7, Interval=0.1));
end TestContainerShip;
