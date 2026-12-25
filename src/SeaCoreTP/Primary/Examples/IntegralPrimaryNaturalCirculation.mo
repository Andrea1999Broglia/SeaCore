within SeaCoreTP.Primary.Examples;
model IntegralPrimaryNaturalCirculation
  "SeaCoreTP integral primary at 2 % power: pumps tripped at 10 s, natural circulation reached by the transient; feedback and xenon off, so the power stays at 2 %"
  extends BaseIntegralPrimary(primario(n_start=0.02, portata_min=0,
    nocciolo(dfb=SeaCore.Reactor.Data.Feedbacks(alpha_D=0, alpha_M=0), xeno=false)));
  Modelica.Blocks.Sources.Constant T_sec(k=dp.T_secondario);
  Modelica.Blocks.Sources.BooleanStep pompe[dp.nPompe](each startTime=10, each startValue=true)
    "Motors off at 10 s: a ThermoPower pump without torque cannot start in natural circulation (A-TP-NUM-07)";
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_sec.y, gv1.T_sec);
  connect(T_sec.y, gv2.T_sec);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-8, Interval=1),
    Documentation(info="<html>
<p>Natural circulation at a known power (A-TP-NUM-07): after the pump trip the core heats up and, with the feedback on,
the power would fall and then keep drifting for hours (xenon build-up and decay heat), so the primary would never reach
a steady state to compare with the analytic estimate. Doppler and moderator coefficients and xenon are set to zero in
this bench: the core stays critical at 2 % (decay heat at equilibrium) and the primary settles in a few loop times.</p>
</html>"));
end IntegralPrimaryNaturalCirculation;
