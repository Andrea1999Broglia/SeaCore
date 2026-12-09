within SeaCore.Propulsion.Examples;
model TestContainerShip
  "Container ship at its design speed with 1 shaft and 2 motors in tandem (ideal switchboard), then crash stop: from full ahead to 70 % astern in 120 s, slower reversal as on merchant ships (as in Plant.Examples.ContainerShip.CrashStop)"
  extends Modelica.Icons.Example;
  import Modelica.Units.SI;
  parameter SeaCore.Propulsion.Data.Ship dn = SeaCore.Propulsion.Data.ContainerShip();
  parameter SeaCore.Electrical.Data.Grid dr;

  Modelica.Electrical.Analog.Sources.ConstantVoltage quadro(V=dr.V_nom) "Ideal switchboard";
  Modelica.Electrical.Analog.Basic.Ground massa;
  SeaCore.Propulsion.Components.PropulsionMotor motore[2](each dn=dn, each dr=dr, use_tau_rif={false, dn.nAssi == 1})
    "One motor per shaft, or both in tandem on one shaft (motor 2 follows motor 1)";
  Modelica.Mechanics.Rotational.Components.Inertia asse[dn.nAssi](each J=dn.J_asse, each w(start=dn.w_nom));
  SeaCore.Propulsion.Components.Propeller elica[dn.nAssi](each dn=dn);
  SeaCore.Propulsion.Components.Hull scafo(dn=dn, v_start=dn.v_nom);
  Modelica.Blocks.Sources.Ramp telegrafo(height=-1.7*dn.w_nom, offset=dn.w_nom, startTime=300, duration=120)
    "Full ahead -> 70 % astern";

  SI.Power P_el = motore[1].P_el + motore[2].P_el "Electrical propulsion power";

initial equation
  for j in 1:dn.nAssi loop
    der(asse[j].w) = 0;
  end for;

equation
  connect(quadro.n, massa.p);
  for k in 1:2 loop
    connect(motore[k].p, quadro.p);
    connect(motore[k].n, massa.p);
    connect(telegrafo.y, motore[k].w_rif);
    connect(motore[k].asse, asse[min(k, dn.nAssi)].flange_a);
  end for;
  connect(motore[1].tau_richiesta, motore[2].tau_rif) "Tandem only (the input exists only in the follower)";
  for j in 1:dn.nAssi loop
    connect(asse[j].flange_b, elica[j].asse);
    connect(elica[j].scafo, scafo.flange);
  end for;

  annotation (experiment(StartTime=0, StopTime=1500, Tolerance=1e-7, Interval=0.1));
end TestContainerShip;
