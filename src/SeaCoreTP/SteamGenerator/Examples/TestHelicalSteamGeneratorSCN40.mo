within SeaCoreTP.SteamGenerator.Examples;
model TestHelicalSteamGeneratorSCN40 "As TestHelicalSteamGeneratorSC, with 40 nodes (grid convergence)"
  extends TestHelicalSteamGeneratorSC(n=40, gv(h_start_tubi=h_start, T_parete_start_nodi=T_start));
protected
  // Start values from the steady state of TestHelicalSteamGeneratorSCN80 at 299 s (A-TP-SG-04): the 20-node SeaCore
  // profile interpolated as in the other grids left the initial Newton of this grid on a wrong branch (vapour enthalpy
  // 8-9 MJ/kg, outside IF97, at the first homotopy step); with these values it initialises in 3 homotopy steps
  final parameter Modelica.Units.SI.SpecificEnthalpy h_start[40] = {
      792148, 930236, 1028775, 1099220, 1149809, 1187896, 1222618, 1258702, 1296376, 1335780, 1377016, 1420166,
      1465302, 1512494, 1561807, 1613310, 1667072, 1723163, 1781658, 1842631, 1906161, 1972327, 2041210, 2112890,
      2187447, 2264958, 2345492, 2429105, 2515828, 2577276, 2620135, 2663894, 2708440, 2753516, 2797670, 2840002,
      2873453, 2895726, 2909528, 2917963}
    "Volume enthalpies: nodes 3, 5, ..., 81 of the 80-node tube";
  final parameter Modelica.Units.SI.Temperature T_start[40] = {
      511.46, 525.74, 536.12, 543.48, 548.68, 552.03, 553.26, 553.45, 553.6, 553.75, 553.89, 554.04, 554.21, 554.38,
      554.57, 554.77, 554.98, 555.21, 555.45, 555.7, 555.97, 556.25, 556.55, 556.87, 557.2, 557.55, 557.93, 558.32,
      558.74, 565.24, 569.88, 570.23, 570.62, 571.07, 571.83, 572.77, 575.17, 577.93, 579.98, 581.28}
    "Wall volumes: mean of the two 80-node volumes";
  annotation (experiment(StartTime=0, StopTime=1500, Tolerance=1e-6, Interval=1));
end TestHelicalSteamGeneratorSCN40;
