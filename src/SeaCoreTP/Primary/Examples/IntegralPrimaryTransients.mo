within SeaCoreTP.Primary.Examples;
model IntegralPrimaryTransients
  "SeaCoreTP integral primary with the pressurizer in the head: step of the ideal SG temperature, heaters, spray"
  extends BaseIntegralPrimary(
    redeclare Modelica.Blocks.Sources.Step Q_risc(height=500e3, offset=dp.Q_perdite_prz, startTime=200)
      "Heaters: equal to the losses, +500 kW at 200 s",
    redeclare Modelica.Blocks.Sources.Pulse spray(amplitude=1, width=5, period=400, startTime=300)
      "Spray open from 300 to 320 s");
  Modelica.Blocks.Sources.Step T_sec(height=5, offset=dp.T_secondario, startTime=20)
    "Secondary +5 K at 20 s: the primary heats up and expands (insurge)";
  Modelica.Blocks.Sources.BooleanConstant pompe[dp.nPompe](each k=true);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_sec.y, gv1.T_sec);
  connect(T_sec.y, gv2.T_sec);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=400, Tolerance=1e-6, Interval=0.1));
end IntegralPrimaryTransients;
