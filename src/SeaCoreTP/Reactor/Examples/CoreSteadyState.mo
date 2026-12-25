within SeaCoreTP.Reactor.Examples;
model CoreSteadyState "Core at nominal steady state: it must stay still"
  extends BaseCore;
  Modelica.Blocks.Sources.Constant T_in(k=dn.T_ingresso_nom);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_in.y, ingresso.in_T);
  connect(scram.y, nocciolo.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-7, Interval=0.1));
end CoreSteadyState;
