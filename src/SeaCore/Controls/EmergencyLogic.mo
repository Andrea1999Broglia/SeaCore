within SeaCore.Controls;
block EmergencyLogic "After a scram: turbine trip, propulsion stop, essential loads, diesel start"
  import Modelica.Units.SI;
  parameter SI.Time ritardo_scatto = 1 "Delay of the turbine trip after the scram";
  parameter SI.Frequency f_min = 58 "Below this frequency the diesel starts also without a scram";
  Modelica.Blocks.Interfaces.BooleanInput scram;
  Modelica.Blocks.Interfaces.RealInput f(unit="Hz") "Switchboard frequency";
  Modelica.Blocks.Interfaces.BooleanOutput scatto_turbine "Emergency stop valves closed, TG breakers open";
  Modelica.Blocks.Interfaces.BooleanOutput emergenza "Loads reduced to the essential ones, propulsion stopped";
  Modelica.Blocks.Interfaces.BooleanOutput avvio_diesel;
  discrete SI.Time t_scram(start=1e9, fixed=true);
  discrete Boolean bassa_frequenza(start=false, fixed=true);
equation
  when scram then
    t_scram = time;
  end when;
  when f < f_min then
    bassa_frequenza = true;
  end when;
  scatto_turbine = time >= t_scram + ritardo_scatto;
  emergenza = scatto_turbine or bassa_frequenza;
  avvio_diesel = emergenza;
end EmergencyLogic;
