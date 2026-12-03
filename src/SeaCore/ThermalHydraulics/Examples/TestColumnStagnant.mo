within SeaCore.ThermalHydraulics.Examples;
model TestColumnStagnant "As TestColonnaRollio, but with relative pressure states and an m_flow_small 100 times smaller (stagnant branch)"
  extends SeaCore.ThermalHydraulics.Examples.TestColumnRolling(colonna(m_flow_small=1e-3*10, pressioneRelativa=true));
  annotation (experiment(StartTime=0, StopTime=30, Tolerance=1e-6, Interval=0.05));
end TestColumnStagnant;
