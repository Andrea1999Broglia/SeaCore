within SeaCoreTP.Plant.Examples.ContainerShip;
model HeavySeaIPWR "Container ship with the SeaCoreTP iPWR (1 shaft, 2 motors in tandem): iPWR: complete ship at its design speed in a heavy sea with roll ±10° (25 s), pitch ±2° (10 s), heave ±0.5 m/s2 (10 s)"
  // Motions of the container ship (A-PRO-14): roll period 25 s as the natural roll period of the C11 post-Panamax container ship (262 m, B 40 m,
  // GM 1.965 m: 25.1 s, REF-108); pitch and heave at the 10 s mean period of the H1/3 = 5 m sea of the same study, with
  // amplitudes reduced for a 273 m hull in 156 m waves (hypothesis); roll amplitude ±10° (hypothesis)
  extends Modelica.Icons.Example;
  SeaCoreTP.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(), usaBloccoEstrazione=true, usaBypassTmedia=true,
    usaPRHRS=false, scram_manuale=false, w_asse_rif=impianto.dn.w_nom,
    nave(rollio_amp=Modelica.Units.Conversions.from_deg(10), rollio_T=25, beccheggio_amp=Modelica.Units.Conversions.from_deg(2), beccheggio_T=10, sussulto_amp=0.5, sussulto_T=10));
  annotation (experiment(StartTime=0, StopTime=2500, Tolerance=1e-6, Interval=0.25));
end HeavySeaIPWR;
