within SeaCoreTP.Secondary.Examples;
model TestTurbineLineIPWRSeaCore
  "SeaCore turbine line on the bench of TestTurbineLineIPWR (MSL components only, reference for the comparison)"
  extends SeaCore.Secondary.Examples.TestTurbineLine(ds=SeaCore.Secondary.Data.SecondaryIPWR(),
    gvVapore(h=Medium.specificEnthalpy_pT(ds.p_vapore, Medium.saturationTemperature(ds.p_vapore) + 38)), apertura(k=0.53));
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-6, Interval=0.1));
end TestTurbineLineIPWRSeaCore;
