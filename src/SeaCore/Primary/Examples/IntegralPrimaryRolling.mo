within SeaCore.Primary.Examples;
model IntegralPrimaryRolling
  "Integral primary (iPWR): natural circulation (2 %) with roll of ±20° and period 10 s: sector flows modulated"
  extends IntegralPrimaryNaturalCirculation(nave(rollio_amp=Modelica.Units.Conversions.from_deg(20), rollio_T=10));
  annotation (experiment(StartTime=0, StopTime=200, Tolerance=1e-8, Interval=0.05));
end IntegralPrimaryRolling;
