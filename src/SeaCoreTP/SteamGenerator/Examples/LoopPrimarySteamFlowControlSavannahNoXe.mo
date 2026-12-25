within SeaCoreTP.SteamGenerator.Examples;
model LoopPrimarySteamFlowControlSavannahNoXe
  "LoopPrimarySteamFlowControlSavannah without xenon (zero I-135 and Xe-135 yields): bounds the effect of the unknown xenon state of the sea trial (SeaCoreTP)"
  extends LoopPrimarySteamFlowControlSavannah(dxe(gamma_I=0, gamma_X=0));
end LoopPrimarySteamFlowControlSavannahNoXe;
