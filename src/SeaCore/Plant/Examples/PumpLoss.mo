within SeaCore.Plant.Examples;
model PumpLoss "Loss of the primary pump of loop 2 at 1500 s: low-flow scram and emergency sequence"
  extends Modelica.Icons.Example;
  SeaCore.Plant.LoopPWRShip impianto(scram_manuale=false, w_asse_rif=impianto.dn.w_nom,
    t_perdita_pompa={1e9, 1500});
  annotation (experiment(StartTime=0, StopTime=2400, Tolerance=1e-8, Interval=0.5),
    Documentation(info="<html><p>Tolerance 1e-8 as for natural circulation (docs/ASSUMPTIONS.md): the flow of loop 2
    reverses around 1538 s and with 1e-6 dassl stays stuck on the reversal.</p></html>"));
end PumpLoss;
