within SeaCoreTP.Primary.Examples;
model IntegralPrimarySteadyState "SeaCoreTP integral primary at full power with ideal SGs: nominal steady state held for 100 s"
  extends BaseIntegralPrimary;
  Modelica.Blocks.Sources.Constant T_sec(k=dp.T_secondario);
  Modelica.Blocks.Sources.BooleanConstant pompe[dp.nPompe](each k=true);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_sec.y, gv1.T_sec);
  connect(T_sec.y, gv2.T_sec);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-6, Interval=0.1));
end IntegralPrimarySteadyState;
