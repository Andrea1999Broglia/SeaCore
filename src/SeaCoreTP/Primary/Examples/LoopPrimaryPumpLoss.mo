within SeaCoreTP.Primary.Examples;
model LoopPrimaryPumpLoss "SeaCoreTP two-loop primary: Loss of the pump of loop 2 at 10 s: reverse flow in the stopped loop, low-flow scram"
  extends BaseLoopPrimary;
  Modelica.Blocks.Sources.Constant T_sec(k=dp.T_secondario);
  Modelica.Blocks.Sources.BooleanConstant pompa1(k=true);
  Modelica.Blocks.Sources.BooleanStep pompa2(startTime=10, startValue=true) "Motor of loop 2 off at 10 s";
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_sec.y, gv1.T_sec);
  connect(T_sec.y, gv2.T_sec);
  connect(pompa1.y, primario.pompa_accesa[1]);
  connect(pompa2.y, primario.pompa_accesa[2]);
  connect(scram.y, primario.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=120, Tolerance=1e-7, Interval=0.05));
end LoopPrimaryPumpLoss;
