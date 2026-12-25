within SeaCoreTP.Reactor.Examples;
model CoreRolling "Core at steady state with roll (20°, 10 s), pitch (5°, 7 s) and heave (1 m/s2, 8 s)"
  extends BaseCore(nave(
    rollio_amp=Modelica.Units.Conversions.from_deg(20), rollio_T=10,
    beccheggio_amp=Modelica.Units.Conversions.from_deg(5), beccheggio_T=7,
    sussulto_amp=1, sussulto_T=8));
  Modelica.Blocks.Sources.Constant T_in(k=dn.T_ingresso_nom);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_in.y, ingresso.in_T);
  connect(scram.y, nocciolo.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=60, Tolerance=1e-7, Interval=0.05));
end CoreRolling;
