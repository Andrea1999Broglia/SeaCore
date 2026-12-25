within SeaCoreTP.Plant.Examples.ContainerShip;
model SteadyStateIPWRSC "As SteadyStateIPWR with the SeaCore correlations in ThermoPower SG modules (HelicalSteamGeneratorSC, TP-D-14)"
  extends SteadyStateIPWR(impianto(
    redeclare model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGeneratorSC(
      inizializzazione=ThermoPower.Choices.Init.Options.fixedState)));
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=1));
end SteadyStateIPWRSC;
