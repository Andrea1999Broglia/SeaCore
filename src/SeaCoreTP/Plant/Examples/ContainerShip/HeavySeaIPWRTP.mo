within SeaCoreTP.Plant.Examples.ContainerShip;
model HeavySeaIPWRTP "As HeavySeaIPWR with the ThermoPower correlations in ThermoPower SG modules (HelicalSteamGenerator, TP-D-14)"
  extends HeavySeaIPWR(impianto(
    dgv=SeaCoreTP.SteamGenerator.Data.HelicalSteamGeneratorTP() "start profile of the ThermoPower module (A-TP-SG-06)",
    redeclare model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGenerator(
      inizializzazione=ThermoPower.Choices.Init.Options.fixedState)));
  annotation (experiment(StartTime=0, StopTime=2500, Tolerance=1e-6, Interval=0.25));
end HeavySeaIPWRTP;
