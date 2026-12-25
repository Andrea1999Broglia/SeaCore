within SeaCore.SteamGenerator.Examples;
model TestHelicalSteamGeneratorQSZeroFlow
  "Quasi-static SG module with the feedwater stopped at 1200 s: without flow the module takes no heat from the primary (L-13)"
  extends TestHelicalSteamGeneratorQS(portata(height=-d.m_vapore));
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=1), Documentation(info="<html>
<p>Energy conservation of the quasi-static module at zero flow. Before the step: design point. After it the steam in
the tubes is stagnant: the wall goes to the local primary temperature and the power taken from the primary must go to
zero. With the wall heat computed with the regularised flow (until 2026-12-15) it stayed at about 1 % of the nominal
power, carried away by no flow (L-13).</p>
</html>"));
end TestHelicalSteamGeneratorQSZeroFlow;
