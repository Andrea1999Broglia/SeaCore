within SeaCoreTP.Primary.Examples;
model IntegralPrimaryRollingDirect
  "SeaCoreTP integral primary in natural circulation (2 %, pumps stopped from the start) with roll of ±20° and period 10 s from the start: the bench of SeaCore.Primary.Examples.IntegralPrimaryRolling"
  extends IntegralPrimaryNaturalCirculationDirect(nave(rollio_amp=Modelica.Units.Conversions.from_deg(20), rollio_T=10));
  annotation (experiment(StartTime=0, StopTime=200, Tolerance=1e-8, Interval=0.05),
    Documentation(info="<html>
<p>Same bench as <code>SeaCore.Primary.Examples.IntegralPrimaryRolling</code>: roll at full amplitude from t = 0, 200 s,
feedback and xenon on; runtime flag <code>-noHomotopyOnFirstTry</code> as <code>IntegralPrimaryNaturalCirculationDirect</code>.
The bench with the trip and the ramped roll, <code>IntegralPrimaryRolling</code>, stays for TP-09.</p>
</html>"));
end IntegralPrimaryRollingDirect;
