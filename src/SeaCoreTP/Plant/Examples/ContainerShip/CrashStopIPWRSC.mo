within SeaCoreTP.Plant.Examples.ContainerShip;
model CrashStopIPWRSC "As CrashStopIPWR with the SeaCore correlations in ThermoPower SG modules (HelicalSteamGeneratorSC, TP-D-14)"
  extends CrashStopIPWR(impianto(
    redeclare model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGeneratorSC(
      inizializzazione=ThermoPower.Choices.Init.Options.fixedState)));
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=0.5));
end CrashStopIPWRSC;
