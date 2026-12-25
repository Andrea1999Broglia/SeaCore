within SeaCoreTP.Primary.Examples;
model LoopPrimaryRolling "SeaCoreTP two-loop primary: Natural circulation (2 % power) with roll of ±20° and period 10 s: flows and power modulated"
  extends LoopPrimaryNaturalCirculation(nave(rollio_amp=Modelica.Units.Conversions.from_deg(20), rollio_T=10));
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-8, Interval=0.05));
end LoopPrimaryRolling;
