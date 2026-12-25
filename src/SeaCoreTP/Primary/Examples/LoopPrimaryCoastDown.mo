within SeaCoreTP.Primary.Examples;
model LoopPrimaryCoastDown "SeaCoreTP two-loop primary: Loss of power to both pumps at 10 s: coast-down, low-flow scram, natural circulation"
  extends BaseLoopPrimary;
  Modelica.Blocks.Sources.Constant T_sec(k=dp.T_secondario);
  Modelica.Blocks.Sources.BooleanStep pompe[2](each startTime=10, each startValue=true) "Motors off at 10 s";
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_sec.y, gv1.T_sec);
  connect(T_sec.y, gv2.T_sec);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=300, Tolerance=1e-8, Interval=0.05));
end LoopPrimaryCoastDown;
