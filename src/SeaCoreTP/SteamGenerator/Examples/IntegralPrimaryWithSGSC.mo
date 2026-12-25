within SeaCoreTP.SteamGenerator.Examples;
model IntegralPrimaryWithSGSC
  "As IntegralPrimaryWithSG, with the SeaCore correlations in the ThermoPower tubes of the SG modules"
  extends IntegralPrimaryWithSG(redeclare model SGModule = SeaCoreTP.SteamGenerator.HelicalSteamGeneratorSC,
    h_start_gv=dgv.h_tubi_regime, T_parete_start_gv=dgv.T_parete_regime);
  annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-6, Interval=0.5));
end IntegralPrimaryWithSGSC;
