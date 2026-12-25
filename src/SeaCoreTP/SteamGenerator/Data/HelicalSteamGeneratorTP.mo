within SeaCoreTP.SteamGenerator.Data;
record HelicalSteamGeneratorTP
  "SG data of SeaCore with the steady-state profile of the SeaCoreTP module with the ThermoPower correlations (start of the ship, A-TP-SG-06)"
  extends SeaCore.SteamGenerator.Data.HelicalSteamGenerator(
    h_tubi_regime={954570, 1123859, 1204933, 1277749, 1355411, 1438224, 1526514, 1620624, 1720914, 1827763, 1941569, 2062750, 2191742, 2328999, 2474994, 2630219, 2793966, 2862568, 2897143, 2914240},
    T_parete_regime={514.00, 539.15, 551.06, 553.06, 553.53, 554.03, 554.56, 555.13, 555.73, 556.36, 557.04, 557.75, 558.51, 559.31, 560.16, 561.06, 562.13, 574.35, 578.83, 581.12});
  annotation (Documentation(info="<html>
<p>Same data as <code>SeaCore.SteamGenerator.Data.HelicalSteamGenerator</code>; only the steady-state profile used to
start the modules changes: that of <code>SeaCoreTP.SteamGenerator.Examples.TestHelicalSteamGenerator</code> (ThermoPower
correlations, 20 volumes, 91.64 MW, 32.5 K of superheat) at 299 s, printed by <code>scripts/tp_profilo_regime_gv.py</code>.
Enthalpies are the outlet enthalpies of the volumes (<code>htilde</code>), wall temperatures the volume temperatures
(<code>Tvol</code>) of <code>MetalTubeFV</code>.</p>
</html>"));
end HelicalSteamGeneratorTP;
