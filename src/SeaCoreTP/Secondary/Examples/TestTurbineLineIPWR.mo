within SeaCoreTP.Secondary.Examples;
model TestTurbineLineIPWR
  "SeaCoreTP turbine line with the iPWR data (superheated steam, SecondaryIPWR) at the opening of the SeaCore ship at steady state (F6)"
  extends SeaCoreTP.Secondary.Examples.TestTurbineLine(ds=SeaCore.Secondary.Data.SecondaryIPWR(),
    gvVapore(h=Medium.specificEnthalpy_pT(ds.p_vapore, Medium.saturationTemperature(ds.p_vapore) + 38)), apertura(k=0.53));
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-6, Interval=0.1),
    Documentation(info="<html><p>Steam at 5.5 MPa with 38 K of superheat (the SeaCore ship at steady state), admission
valve at 0.53. Compared with <code>TestTurbineLineIPWRSeaCore</code> by <code>scripts/test_tp_ship_ipwr.py</code>.</p></html>"));
end TestTurbineLineIPWR;
