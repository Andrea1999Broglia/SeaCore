within SeaCore.Plant.Examples;
model ScramIPWR "iPWR: manual scram at 1500 s: turbine trip, decay heat removal (PRHRS) after the isolation, emergency diesel"
  extends Modelica.Icons.Example;
  SeaCore.Plant.IPWRShip impianto(w_asse_rif=impianto.dn.w_nom);
  Modelica.Blocks.Sources.BooleanStep scram(startTime=1500);
equation
  connect(scram.y, impianto.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=3300, Tolerance=1e-6, Interval=0.5));
end ScramIPWR;
