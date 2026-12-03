within SeaCore.Reactor.Components;
model ScramLogic "Latching protection logic: overpower, high outlet temperature, low flow, manual"
  import Modelica.Units.SI;

  parameter Real n_max(unit="1") = 1.18 "Overpower threshold (relative power)";
  parameter SI.Temperature T_uscita_max = 603.15 "High outlet temperature threshold (330 °C)";
  parameter Real portata_min(unit="1") = 0.85 "Low flow threshold (relative flow)";
  parameter SI.Time t_abilitazione = 0 "Automatic trips enabled from this time (avoids trips at the start)";

  Modelica.Blocks.Interfaces.RealInput n(unit="1") "Relative fission power";
  Modelica.Blocks.Interfaces.RealInput T_uscita(unit="K") "Coolant outlet temperature";
  Modelica.Blocks.Interfaces.RealInput portata(unit="1") "Relative coolant flow";
  Modelica.Blocks.Interfaces.BooleanInput manuale "Manual scram";
  Modelica.Blocks.Interfaces.BooleanOutput scram "Scram (stays true once activated)";

  Boolean trip_potenza = n > n_max;
  Boolean trip_temperatura = T_uscita > T_uscita_max;
  Boolean trip_portata = portata < portata_min;
  Boolean abilitati = time >= t_abilitazione;
  discrete Integer causa(start=0, fixed=true)
    "First cause: 0 none, 1 power, 2 temperature, 3 flow, 4 manual";
  discrete SI.Time t_trip(start=-1, fixed=true) "Time of the scram (-1 if none)";

initial equation
  pre(scram) = false;

equation
  scram = pre(scram) or manuale or (abilitati and (trip_potenza or trip_temperatura or trip_portata));
  when scram then
    t_trip = time;
    causa = if manuale then 4 elseif trip_potenza then 1 elseif trip_temperatura then 2 else 3;
  end when;
end ScramLogic;
