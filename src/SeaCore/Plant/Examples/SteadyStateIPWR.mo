within SeaCore.Plant.Examples;
model SteadyStateIPWR "Complete ship with the iPWR at 25 knots: settling and holding of the steady state"
  extends Modelica.Icons.Example;
  SeaCore.Plant.IPWRShip impianto(usaPRHRS=false, scram_manuale=false, w_asse_rif=impianto.dn.w_nom);
  annotation (experiment(StartTime=0, StopTime=3000, Tolerance=1e-6, Interval=1));
end SteadyStateIPWR;
