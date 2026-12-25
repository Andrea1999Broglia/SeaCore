within SeaCoreTP.Reactor.Examples;
model CoreScram "Manual scram at 10 s with unchanged inlet flow and temperature"
  extends BaseCore;
  Modelica.Blocks.Sources.Constant T_in(k=dn.T_ingresso_nom);
  Modelica.Blocks.Sources.BooleanStep scram(startTime=10);
equation
  connect(T_in.y, ingresso.in_T);
  connect(scram.y, nocciolo.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=610, Tolerance=1e-7, Interval=0.1));
end CoreScram;
