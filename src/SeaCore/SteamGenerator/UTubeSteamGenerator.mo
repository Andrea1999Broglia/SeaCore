within SeaCore.SteamGenerator;
model UTubeSteamGenerator "U-tube SG: tube wall (capacity and conduction) and Åström-Bell secondary side"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Secondary medium" annotation (choicesAllMatching=true);

  parameter SeaCore.SteamGenerator.Data.UTubeSteamGenerator d = SeaCore.SteamGenerator.Data.UTubeSteamGenerator()
    "SG data";
  parameter Integer n = 10 "Wall nodes (equal to the tube nodes of the primary side)";
  parameter SI.Position r[3] = {0, 3.5, 3} "Centre of the tube bundle in the ship frame";
  parameter Boolean regimeIniziale = true "Steady-state initialization (wall and secondary)" annotation (Evaluate=true);
  parameter SI.Temperature T_parete_start = 563.15 "Initial wall temperature (if not at steady state)";
  parameter SI.Length livello_start = d.livello_nom "Initial level";
  parameter Medium.AbsolutePressure p_start = d.p_nom "Initial pressure";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPorts_primario[n] "Inner face of the tubes (towards the primary)";
  Modelica.Fluid.Interfaces.FluidPort_a port_alimento(redeclare package Medium = Medium) "Feedwater";
  Modelica.Fluid.Interfaces.FluidPort_b port_vapore(redeclare package Medium = Medium) "Steam";

  SeaCore.ThermalHydraulics.PlaneWall parete(nNodi=n, A=d.A_parete, s=d.s_tubo, lambda=d.lambda_tubo,
    rho=d.rho_tubo, c=d.c_tubo, regimeIniziale=regimeIniziale, T_start=T_parete_start) "U-tubes";
  SeaCore.SteamGenerator.Components.SecondarySide secondario(redeclare package Medium = Medium, d=d, n=n,
    r=r, regimeIniziale=regimeIniziale, livello_start=livello_start, p_start=p_start);

  SI.HeatFlowRate Q_primario = sum(heatPorts_primario.Q_flow) "Power received from the primary";
  SI.HeatFlowRate Q_secondario = secondario.Q "Power given to the secondary";
  SI.AbsolutePressure p_vapore = secondario.p "Steam pressure";
  SI.Length livello = secondario.livello "Level in the dome";

equation
  connect(heatPorts_primario, parete.heatPorts_a);
  connect(parete.heatPorts_b, secondario.heatPorts);
  connect(port_alimento, secondario.port_alimento);
  connect(secondario.port_vapore, port_vapore);
end UTubeSteamGenerator;
