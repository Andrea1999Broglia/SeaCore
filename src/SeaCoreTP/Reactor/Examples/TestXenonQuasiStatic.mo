within SeaCoreTP.Reactor.Examples;
model TestXenonQuasiStatic "Quasi-static xenon in the core: step of +5 K on the inlet temperature, xenon worth at the equilibrium of the current flux (dual of SeaCore.Reactor.Examples.TestXenonQuasiStatic)"
  extends BaseCore(nocciolo(xenoQuasiStatico=true));
  Modelica.Blocks.Sources.Step T_in(height=5, offset=dn.T_ingresso_nom, startTime=10);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_in.y, ingresso.in_T);
  connect(scram.y, nocciolo.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=300, Tolerance=1e-7, Interval=0.1));
end TestXenonQuasiStatic;
