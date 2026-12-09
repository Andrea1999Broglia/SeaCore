within SeaCore.Controls;
block BatteryManagement
  "Load levelling with a battery: the TGs take a rate-limited version of the switchboard load, the battery the difference"
  import Modelica.Units.SI;
  parameter SI.Time T_misura = 0.2 "Time constant of the measurement of the switchboard load (converter control)";
  parameter Real dP_max(unit="W/s") = 5e6/60 "Maximum rate of change of the load given to the TGs (5 MW/min)";
  parameter SI.Time T_inseguimento = 5 "Time constant with which the load of the TGs follows the switchboard load within the ramp";
  parameter SI.Energy E_nom = 10*3.6e9 "Nominal energy of the battery";
  parameter Real SOC_rif(unit="1") = 0.5 "State of charge kept in steady operation";
  parameter SI.Time T_ricarica = 1800 "Time constant of the restoration of the state of charge";
  parameter SI.Power P_ricarica_max = 3e6 "Maximum power for the restoration of the state of charge";
  parameter SI.Time T_antiwindup = 1 "Time constant with which the load of the TGs takes what the battery cannot give or take";

  Modelica.Blocks.Interfaces.RealInput P_carichi(unit="W") "Switchboard load to level (propulsion, hotel, auxiliaries)";
  Modelica.Blocks.Interfaces.RealInput SOC(unit="1") "State of charge of the battery";
  Modelica.Blocks.Interfaces.RealInput P_rete(unit="W") "Power actually given by the battery";
  Modelica.Blocks.Interfaces.RealOutput P_rif(unit="W") "Power requested to the battery (positive in discharge)";

  SI.Power P_misurato(start=0) "Measured switchboard load";
  SI.Power P_TG(start=0) "Load assigned to the TGs";
  SI.Power P_ricarica = min(P_ricarica_max, max(-P_ricarica_max, E_nom*(SOC_rif - SOC)/T_ricarica))
    "Power to restore the state of charge (positive in charge)";
initial equation
  P_misurato = P_carichi;
  P_TG = P_carichi;
equation
  T_misura*der(P_misurato) = P_carichi - P_misurato;
  der(P_TG) = min(dP_max, max(-dP_max, (P_misurato + P_ricarica - P_TG)/T_inseguimento))
    + (P_misurato - P_rete - P_TG)/T_antiwindup;
  P_rif = P_misurato - P_TG;
  annotation (Documentation(info="<html>
<p>The load assigned to the TGs, <code>P_TG</code>, follows the measured switchboard load (plus the power that
restores the state of charge) with time constant <code>T_inseguimento</code>, but no faster than
<code>dP_max</code>; the battery is asked the difference. When the battery is at its rating or at a limit of the state
of charge, the anti-windup term brings <code>P_TG</code> to what the TGs are actually taking, so the battery takes
over again as soon as it can. Through the speed governors the TGs, and through the turbine admission the reactor, see
the slow part of the load only (A-CTL-20). The switchboard load must not include the battery itself, and the
measurement lag keeps the algebraic loops of the switchboard out of the controller.</p>
</html>"));
end BatteryManagement;
