within SeaCore.Plant.Examples;
model HeavySeaIPWR "iPWR: complete ship at 25 knots with roll ±15° (10 s), pitch ±5° (7 s), heave ±1 m/s2 (8 s)"
  extends Modelica.Icons.Example;
  SeaCore.Plant.IPWRShip impianto(usaPRHRS=false, scram_manuale=false, w_asse_rif=impianto.dn.w_nom,
    nave(rollio_amp=Modelica.Units.Conversions.from_deg(15), rollio_T=10,
      beccheggio_amp=Modelica.Units.Conversions.from_deg(5), beccheggio_T=7, sussulto_amp=1, sussulto_T=8));
  annotation (experiment(StartTime=0, StopTime=2500, Tolerance=1e-6, Interval=0.25));
end HeavySeaIPWR;
