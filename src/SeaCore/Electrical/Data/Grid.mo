within SeaCore.Electrical.Data;
record Grid "Ship grid: turbogenerators and main switchboard (docs/ASSUMPTIONS.md)"
  extends Modelica.Icons.Record;
  import Modelica.Units.SI;

  parameter SI.Voltage V_nom = 6600 "Equivalent switchboard voltage (active power = V i)";
  parameter SI.Frequency f_nom = 60 "Nominal frequency";
  parameter SI.AngularVelocity w_TG = 2*Modelica.Constants.pi*f_nom "TG speed (2 poles: 3600 rpm)";
  parameter SI.Power P_TG = 55e6 "Nominal power of a TG (each covers the total load)";
  parameter Real eta_generatore(unit="1") = 0.975 "Generator efficiency at full power";
  parameter SI.Inertia J_TG = 1500
    "Inertia of turbine and generator of a TG (H = J w^2/(2 P) about 1.9 s on 55 MW; assumption)";
  parameter Real statismo(unit="1") = 0.04 "Droop of the speed governor (4 %: 100 % load -> -4 % speed)";
  final parameter Real k_EMF(unit="V.s/rad") = V_nom/w_TG "Generator constant (v = k w)";
  final parameter SI.Resistance R_generatore = (1 - eta_generatore)*V_nom^2/P_TG
    "Equivalent loss resistance: (1 - eta) P_TG at full current";
end Grid;
