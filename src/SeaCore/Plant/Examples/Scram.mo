within SeaCore.Plant.Examples;
model Scram "Manual scram at 1500 s: turbine trip, decay heat to the condenser through the bypass, emergency diesel"
  extends Modelica.Icons.Example;
  SeaCore.Plant.LoopPWRShip impianto(w_asse_rif=impianto.dn.w_nom);
  Modelica.Blocks.Sources.BooleanStep scram(startTime=1500);
equation
  connect(scram.y, impianto.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=3300, Tolerance=1e-6, Interval=0.5));
end Scram;
