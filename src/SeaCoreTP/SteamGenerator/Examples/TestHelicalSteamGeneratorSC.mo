within SeaCoreTP.SteamGenerator.Examples;
model TestHelicalSteamGeneratorSC
  "As TestHelicalSteamGenerator, with the SeaCore correlations in the ThermoPower tubes"
  extends TestHelicalSteamGenerator(redeclare model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGeneratorSC);
  annotation (experiment(StartTime=0, StopTime=1500, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorSC;
