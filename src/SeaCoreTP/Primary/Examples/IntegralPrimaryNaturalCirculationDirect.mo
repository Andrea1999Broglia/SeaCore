within SeaCoreTP.Primary.Examples;
model IntegralPrimaryNaturalCirculationDirect
  "SeaCoreTP integral primary in natural circulation at 2 % power, initialised directly with the pumps stopped: the bench of SeaCore.Primary.Examples.IntegralPrimaryNaturalCirculation"
  extends BaseIntegralPrimary(primario(n_start=0.02, portata_min=0, pompeRegime=false,
    w_pompe_start=zeros(dp.nPompe), m_flow_start=80, pompa(each nu(start=80/(dp.nPompe*dp.m_flow_pompa)))));
  Modelica.Blocks.Sources.Constant T_sec(k=dp.T_secondario);
  Modelica.Blocks.Sources.BooleanConstant pompe[dp.nPompe](each k=false);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_sec.y, gv1.T_sec);
  connect(T_sec.y, gv2.T_sec);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=200, Tolerance=1e-8, Interval=0.1),
    Documentation(info="<html>
<p>Same bench as <code>SeaCore.Primary.Examples.IntegralPrimaryNaturalCirculation</code> (comparison
on the same bench): steady state at 2 % with the pumps stopped from the start, Doppler, moderator and xenon on, 200 s.
The initialisation needs the runtime flag <code>-noHomotopyOnFirstTry</code> (A-TP-NUM-08): the homotopy of the
ThermoPower components stalls at its first step (lambda = 0), while the Newton iteration from the start values converges.
The bench with the pump trip, <code>IntegralPrimaryNaturalCirculation</code>, stays for TP-08.</p>
</html>"));
end IntegralPrimaryNaturalCirculationDirect;
