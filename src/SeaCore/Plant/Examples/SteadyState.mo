within SeaCore.Plant.Examples;
model SteadyState "Complete ship at 25 knots: settling and holding of the steady state"
  extends Modelica.Icons.Example;
  SeaCore.Plant.LoopPWRShip impianto(scram_manuale=false, w_asse_rif=impianto.dn.w_nom);
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=1));
end SteadyState;
