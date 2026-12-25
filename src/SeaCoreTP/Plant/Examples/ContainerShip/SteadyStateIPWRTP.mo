within SeaCoreTP.Plant.Examples.ContainerShip;
model SteadyStateIPWRTP "As SteadyStateIPWR with the ThermoPower correlations in ThermoPower SG modules (HelicalSteamGenerator, TP-D-14)"
  extends SteadyStateIPWR(impianto(
    dgv=SeaCoreTP.SteamGenerator.Data.HelicalSteamGeneratorTP() "start profile of the ThermoPower module (A-TP-SG-06)",
    redeclare model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGenerator(
      inizializzazione=ThermoPower.Choices.Init.Options.fixedState)));
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=1));
end SteadyStateIPWRTP;
