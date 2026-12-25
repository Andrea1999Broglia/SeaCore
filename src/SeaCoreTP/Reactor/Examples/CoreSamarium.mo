within SeaCoreTP.Reactor.Examples;
model CoreSamarium "Core with samarium and sqrt(T) Doppler, at nominal steady state: it must stay still"
  extends BaseCore(nocciolo(samario=true, dfb=SeaCore.Reactor.Data.Feedbacks(dopplerRadice=true)));
  Modelica.Blocks.Sources.Constant T_in(k=dn.T_ingresso_nom);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_in.y, ingresso.in_T);
  connect(scram.y, nocciolo.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-7, Interval=0.1));
end CoreSamarium;
