within SeaCore.Plant.Examples;
model PumpLossIPWR "iPWR: loss of 1 of the 4 canned-motor pumps at 1500 s (sector 2)"
  extends Modelica.Icons.Example;
  SeaCore.Plant.IPWRShip impianto(scram_manuale=false, w_asse_rif=impianto.dn.w_nom,
    t_perdita_pompa={1e9, 1e9, 1e9, 1500});
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-6, Interval=0.5),
    Documentation(info="<html><p>The stopped pump goes into reverse flow, driven by the other three through the headers.
    Tolerance 1e-6 as the other scenarios of the iPWR ship: with 1e-8 (rule for the low-flow cases, born with the
    finite-volume SG) DASSL chased a noise of 1e-7 kg/s in the headers and ran at 0.02 times real time in the initial
    steady state (launch of 2026-10-02); the result at 1e-8 (scram at 1506.9 s, minimum core flow 80.1 %, stopped pump
    at -164.1 kg/s) is the reference of the comparison (A-NUM-02).</p></html>"));
end PumpLossIPWR;
