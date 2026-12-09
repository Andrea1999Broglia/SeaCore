within SeaCore.Reactor.Examples;
model CoreNodes "Core with 10 axial nodes and truncated-cosine shape, at nominal steady state"
  extends BaseCore(nocciolo(nNodi=10));
  Modelica.Blocks.Sources.Constant T_in(k=dn.T_ingresso_nom);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_in.y, ingresso.T_in);
  connect(scram.y, nocciolo.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-7, Interval=0.1));
end CoreNodes;
