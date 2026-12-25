within SeaCoreTP.SteamGenerator.Examples;
model LoopPrimarySteamFlowControlSavannah
  "LoopPrimarySteamFlowControl with the reactivity coefficients measured at power on NS Savannah (REF-129), on the SeaCoreTP plant: temperature 3.25 cents/°F, power 1.25 cents/MW"
  extends LoopPrimarySteamFlowControl(dfb(alpha_D=-1.69e-5, alpha_M=-3.63e-4));
  // Savannah, at power (REF-129, Part II pp. 147-148, mid-range): temperature 3.0-3.5 cents/°F = 5.85 cents/K, power
  // 1.0-1.5 cents/MW x 74 MWt = 92.5 cents per full power. In dollars of this core (beta = 0.0065: 1 cent = 6.5 pcm):
  // isothermal alpha_M + alpha_D = -38.0 pcm/K; power defect alpha_D*(Tf - Tm) at full power = -601 pcm, with
  // Tf - Tm = 356 K of this core at 180 MW, alpha_D = -1.69 pcm/K and alpha_M = -36.3 pcm/K.
end LoopPrimarySteamFlowControlSavannah;
