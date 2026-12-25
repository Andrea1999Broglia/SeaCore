within SeaCoreTP.Plant.Examples.ContainerShip;
model HeavySeaIPWRSC "As HeavySeaIPWR with the SeaCore correlations in ThermoPower SG modules (HelicalSteamGeneratorSC, TP-D-14)"
  extends HeavySeaIPWR(impianto(
    redeclare model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGeneratorSC(
      inizializzazione=ThermoPower.Choices.Init.Options.fixedState)));
  annotation (experiment(StartTime=0, StopTime=2500, Tolerance=1e-6, Interval=0.25));
end HeavySeaIPWRSC;
