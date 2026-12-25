within SeaCoreTP.Reactor.Examples;
model CoreInletTemperature "Step of +5 K on the inlet temperature: the power falls by feedback"
  extends BaseCore;
  Modelica.Blocks.Sources.Step T_in(height=5, offset=dn.T_ingresso_nom, startTime=10);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_in.y, ingresso.in_T);
  connect(scram.y, nocciolo.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=300, Tolerance=1e-7, Interval=0.1));
end CoreInletTemperature;
