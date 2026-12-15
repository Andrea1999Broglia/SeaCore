within SeaCore.Plant;
model LoopPWRShip "Complete turbo-electric ship: 180 MWt, 2 loops, 2 SGs, 2 TGs, switchboard, 1 or 2 shafts, controls and protections"
  import Modelica.Units.SI;
  replaceable package Medium = Modelica.Media.Water.StandardWater;

  parameter SeaCore.Primary.Data.LoopPrimary dp = SeaCore.Primary.Data.LoopPrimary();
  parameter SeaCore.SteamGenerator.Data.UTubeSteamGenerator dgv = SeaCore.SteamGenerator.Data.UTubeSteamGenerator();
  parameter SeaCore.Secondary.Data.Secondary ds = SeaCore.Secondary.Data.Secondary();
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid();
  parameter SeaCore.Propulsion.Data.Ship dn = SeaCore.Propulsion.Data.ContainerShip();
  parameter SI.Velocity v_start = dn.v_nom "Initial ship speed";
  parameter SI.Power P_hotel = dn.P_hotel "Hotel loads";
  parameter SI.Time t_scatto_TG[2] = {1e9, 1e9} "Times of the manual trip of each TG (scenarios)";
  parameter SI.Time t_perdita_pompa[2] = {1e9, 1e9} "Times of the loss of the primary pumps (scenarios)";

  inner Modelica.Fluid.System system
    annotation (Placement(transformation(extent={{-547,218},{-523,242}})));
  inner SeaCore.Environment.ShipMotion nave
    annotation (Placement(transformation(extent={{-511,214},{-479,246}})));

  // External commands
  Modelica.Blocks.Interfaces.RealInput w_asse_rif(unit="rad/s") "Telegraph: requested shaft speed"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={218,235}), iconTransformation(extent={{-120,30},{-100,50}})));
  Modelica.Blocks.Interfaces.BooleanInput scram_manuale
    annotation (Placement(transformation(extent={{-505,-24},{-485,-4}}), iconTransformation(extent={{-120,-50},{-100,-30}})));

  // Reactor, primary and SGs
  SeaCore.Primary.LoopPrimary primario(redeclare package Medium = Medium, dp=dp,
    scambioGV=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter)
    annotation (Placement(transformation(extent={{-350,-50},{-250,70}})));
  // The SGs start from the start values (5.5 MPa, nominal level): the primary sees a known saturation temperature and
  // initialises at steady state by itself; the steam cycle settles in the first minutes.
  SeaCore.SteamGenerator.UTubeSteamGenerator gv[2](redeclare each package Medium = Medium, each d=dgv,
    each n=2*dp.nNodi_gv, r={{0, dp.y_gv, 3}, {0, -dp.y_gv, 3}}, each regimeIniziale=false,
    each T_parete_start=551, secondario(each x_start=0.33))
    annotation (Placement(transformation(extent={{-185,-50},{-115,50}})));

  // Steam cycle (one train per SG); the secondary starts from the start values and reaches steady state
  SeaCore.Secondary.Components.TurbineLine linea[2](redeclare each package Medium = Medium, each ds=ds,
    cassa(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    crossover(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    separatore(each regimeIniziale=false), condensatore(each regimeIniziale=false))
    annotation (Placement(transformation(extent={{-90,-20},{10,80}})));
  SeaCore.Secondary.Components.FeedwaterSystem alimento[2](redeclare each package Medium = Medium, each ds=ds,
    degasatore(each regimeIniziale=false), mantello(each regimeIniziale=false),
    tubiPreriscaldatore(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    pompaCondensa(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    pompaAlimento(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart))
    annotation (Placement(transformation(extent={{-90,-155},{10,-65}})));
  Modelica.Blocks.Sources.Constant m_mare(k=ds.m_mare)
    annotation (Placement(transformation(extent={{-63,157},{-47,173}})));
  Modelica.Blocks.Sources.Constant T_mare(k=ds.T_mare)
    annotation (Placement(transformation(extent={{-63,187},{-47,203}})));

  // Turbogenerators and switchboard
  Modelica.Mechanics.Rotational.Components.Inertia rotore[2](each J=dr.J_TG, each w(start=dr.w_TG, fixed=true))
    annotation (Placement(transformation(extent={{25,15},{55,45}})));
  SeaCore.Electrical.Components.Generator gen[2](each dr=dr)
    annotation (Placement(transformation(extent={{70,10},{110,50}})));
  Modelica.Electrical.Analog.Basic.Ground massa
    annotation (Placement(transformation(extent={{432,-150},{448,-134}})));
  parameter SI.Power P_essenziali = 2e6 "Essential hotel loads (in an emergency)";
  parameter SI.AbsolutePressure p_bypass = 6.2e6 "Steam pressure above which the bypass to the condenser opens";
  parameter Boolean usaBypassTmedia = false
    "true: the bypass to the condenser also opens on the mean-temperature error, as the load-rejection steam dump of PWRs
    (A-CTL-19; container ship): the steam the propulsion no longer takes keeps loading the reactor"
    annotation (Evaluate=true);
  parameter SI.TemperatureDifference dT_bypass_inizio = 0.5
    "Mean temperature above the reference at which the bypass starts to open on the temperature (A-CTL-19)";
  parameter SI.TemperatureDifference dT_bypass_pieno = 3.5
    "Mean temperature above the reference at which the bypass is fully open on the temperature (A-CTL-19)";
  parameter SI.Time T_bypass = 3
    "Time constant of the bypass opening on the temperature (valve actuator; REF-109: a bank of dump valves strokes from 0 to
    100 % in 3 s)";
  parameter SI.PressureDifference dp_consenso_bypass = 0.5e6
    "Steam pressure above p_limite_inizio over which the bypass on the temperature is fully permitted: it closes as the steam
    falls towards the propulsion limiter, so it cannot drag the steam pressure below it (A-CTL-19, R-L5-3)";
  parameter Boolean usaBatteria = false
    "true: battery on the switchboard levelling the load of the TGs (A-EL-05, A-CTL-20; mitigation case of the crash stop
    of the container ship)" annotation (Evaluate=true);
  parameter SI.Power P_batteria = 30e6 "Converter rating of the battery (A-EL-05)";
  parameter SI.Energy E_batteria = 10*3.6e9 "Nominal energy of the battery (10 MWh, A-EL-05)";
  parameter Real dP_TG_max(unit="W/s") = 5e6/60
    "Maximum rate of change of the load given to the TGs with the battery (5 MW/min, A-CTL-20)";
  SeaCore.Electrical.Components.Battery batteria(dr=dr, P_max=P_batteria, E_nom=E_batteria) if usaBatteria
    "Battery energy storage on the switchboard"
    annotation (Placement(transformation(extent={{330,-115},{360,-85}})));
  SeaCore.Controls.BatteryManagement gestioneBatteria(E_nom=E_batteria, dP_max=dP_TG_max) if usaBatteria
    "Load levelling: the TGs take the slow part of the load, the battery the rest"
    annotation (Placement(transformation(extent={{385,-115},{415,-85}})));
  Modelica.Blocks.Sources.RealExpression P_da_livellare(y=P_propulsione + ausiliari.P_assorbita
    + (if logica.emergenza then P_essenziali else P_hotel)) if usaBatteria
    "Switchboard load levelled by the battery (the braking resistor is left to the frequency)"
    annotation (Placement(transformation(extent={{338,-178},{362,-162}})));
  SeaCore.Electrical.Components.PowerLoad hotel(dr=dr, use_P_in=true) "Hotel loads"
    annotation (Placement(transformation(extent={{180,-115},{210,-85}})));
  Modelica.Blocks.Sources.RealExpression P_hotel_attuale(y=(if logica.emergenza then P_essenziali else P_hotel)
    + P_resistenza_quadro) "Hotel loads and switchboard braking resistor"
    annotation (Placement(transformation(extent={{181,-178},{205,-162}})));
  SI.Power P_resistenza_quadro = if dn.P_resistenza_quadro > 0 then dn.P_resistenza_quadro*min(1, max(0,
    (f - dn.f_resistenza_inizio)/(dn.f_resistenza_fine - dn.f_resistenza_inizio))) else 0
    "Switchboard braking resistor driven by the frequency (container ship: load rejections with a low hotel load)";
  Modelica.Electrical.Analog.Ideal.IdealOpeningSwitch interruttoreTG[2](each Ron=1e-4, each Goff=1e-6)
    "TG breakers (they open on the turbine trip)"
    annotation (Placement(transformation(extent={{123,28},{143,48}})));
  SeaCore.Electrical.Components.EmergencyDiesel diesel(dr=dr, inParallelo=true)
    "Connected in parallel at zero power: on the TG trip it takes the essential loads"
    annotation (Placement(transformation(extent={{280,-115},{310,-85}})));
  Modelica.Blocks.Continuous.FirstOrder chiusuraRapida[2](each T=0.3, each initType=Modelica.Blocks.Types.Init.InitialOutput,
    each y_start=1) "Emergency stop valves of each TG: 1 open, 0 closed"
    annotation (Placement(transformation(extent={{69,156},{51,174}})));
  Boolean scattoTG[2] = {logica.scatto_turbine or time >= t_scatto_TG[k] for k in 1:2} "Trip of each TG";
  Modelica.Blocks.Sources.RealExpression comandoArresto[2](y={if scattoTG[k] then 0 else 1 for k in 1:2})
    annotation (Placement(transformation(extent={{105,157},{85,173}})));
  SeaCore.Controls.EmergencyLogic logica
    annotation (Placement(transformation(extent={{280,-183},{306,-157}})));
  discrete Boolean apertoTG[2](each start=false, each fixed=true)
    "TG breakers open: sequential trip, after the trip they open on reverse power (no overspeed)";
  SeaCore.Electrical.Components.PowerLoad ausiliari(dr=dr, use_P_in=true)
    "Primary and secondary pumps, pressurizer heaters"
    annotation (Placement(transformation(extent={{230,-115},{260,-85}})));
  Modelica.Blocks.Sources.RealExpression P_ausiliari(y=(sum(primario.W_pompe) + alimento[1].W_pompe
    + alimento[2].W_pompe)/0.95 + primario.pressurizzatore.Q_riscaldatori) "Motor efficiency 0.95"
    annotation (Placement(transformation(extent={{231,-178},{255,-162}})));

  // Propulsion
  SeaCore.Propulsion.Components.PropulsionMotor motore[2](each dn=dn, each dr=dr, each use_limite=true,
    use_tau_rif={false, dn.nAssi == 1}) "Propulsion motors (one per shaft, or in tandem on one shaft: motor 2 follows motor 1)"
    annotation (Placement(transformation(extent={{210,10},{250,50}})));
  parameter SI.Power P_TG_disponibile = 29e6 "Electrical power of a TG (2 x 50 %: each carries half of the plant)";
  Modelica.Blocks.Sources.RealExpression limiteTG(y=min(1, max(0, ((if scattoTG[1] then 0 else 1) + (if scattoTG[2] then 0 else 1))
    *P_TG_disponibile - P_hotel - 1.5e6)/(2*dn.P_motore))) "Propulsion allowed by the TGs in service"
    annotation (Placement(transformation(extent={{327,137},{303,153}})));
  Modelica.Blocks.Nonlinear.SlewRateLimiter rampaTG(Rising=1/60, Falling=-1/10,
    initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=1) "Shedding of the propulsion load in 10 s"
    annotation (Placement(transformation(extent={{279,136},{261,154}})));
  parameter Boolean usaLimitePressione = true
    "Low-steam-pressure limiter on the propulsion (A-CTL-17); false only for the sensitivity case without it";
  parameter SI.AbsolutePressure p_limite_inizio = 4.8e6
    "Steam pressure below which the propulsion power is reduced (below the steam pressure of every SG in service outside the crash stop, A-CTL-17)";
  parameter SI.AbsolutePressure p_limite_zero = 4.3e6
    "Steam pressure at which the propulsion power is zero (above the 4.2 MPa low-steam-pressure trip of SMART, REF-30)";
  Real limitePressione(unit="1") = if usaLimitePressione then min({if scattoTG[k] then 1 else min(1, max(0,
    (gv[k].p_vapore - p_limite_zero)/(p_limite_inizio - p_limite_zero))) for k in 1:2}) else 1
    "Propulsion allowed by the steam pressure of the SGs of the TGs in service";
  Modelica.Blocks.Sources.RealExpression gestionePotenza(y=rampaEmergenza.y*min({rampaTG.y, min(1, max(0, (f - 58)/(59.5 - 58))),
    limitePressione}))
    "Power management: the propulsion gives up power below 59.5 Hz or below 4.8 MPa of steam; in an emergency it goes
    to zero in 30 s"
    annotation (Placement(transformation(extent={{284,96},{256,114}})));
  Modelica.Blocks.Sources.RealExpression comandoEmergenza(y=if logica.emergenza then 0 else 1)
    annotation (Placement(transformation(extent={{327,172},{303,188}})));
  Modelica.Blocks.Nonlinear.SlewRateLimiter rampaEmergenza(Rising=1, Falling=-1/30,
    initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=1) "Propulsion reduction in 30 s"
    annotation (Placement(transformation(extent={{279,171},{261,189}})));
  Modelica.Mechanics.Rotational.Components.Inertia asse[dn.nAssi](each J=dn.J_asse, each w(start=dn.w_nom))
    annotation (Placement(transformation(extent={{273,18},{297,42}})));
  SeaCore.Propulsion.Components.Propeller elica[dn.nAssi](each dn=dn)
    annotation (Placement(transformation(extent={{311,16},{339,44}})));
  SeaCore.Propulsion.Components.Hull scafo(dn=dn, v_start=v_start)
    annotation (Placement(transformation(extent={{360,-5},{430,65}})));

  // Controls
  parameter SI.MassFlowRate m_vapore_pieno_carico = 40 "Steam flow per SG at full load (design speed): load = 1";
  parameter Boolean usaBloccoEstrazione = false
    "true: regulating-rod withdrawal prohibit on high start-up rate (Controls.RodWithdrawalBlock, REF-105)"
    annotation (Evaluate=true);
  parameter Boolean usaAntiWindup = false
    "true: anti-windup of the rod controller on the command after the withdrawal prohibit (Controls.PIAntiWindup, A-CTL-21)"
    annotation (Evaluate=true);
  SeaCore.Controls.RodWithdrawalBlock bloccoEstrazione(n=primario.nocciolo.n, z=primario.nocciolo.barre.z)
    if usaBloccoEstrazione "Rod withdrawal prohibit on high start-up rate"
    annotation (Placement(transformation(extent={{-286,136},{-314,164}})));
  SeaCore.Controls.MeanTemperatureController regBarre(z_start=primario.z_barre_start, usaAntiWindup=usaAntiWindup, programma=true)
    "Mean-temperature programme: 280 °C at no load, 295 °C at full load"
    annotation (Placement(transformation(extent={{-206,126},{-254,174}})));
  Modelica.Blocks.Sources.RealExpression caricoTurbine(y=(linea[1].m_vapore + linea[2].m_vapore)/(2*m_vapore_pieno_carico))
    "Turbine load (admitted steam flow)"
    annotation (Placement(transformation(extent={{-98,147},{-122,163}})));
  Modelica.Blocks.Continuous.FirstOrder filtroCarico(T=60, initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=1)
    "Filter of the load signal of the mean-temperature programme (starts from full load)"
    annotation (Placement(transformation(extent={{-145,145},{-165,165}})));
  SeaCore.Controls.PressureController regPressione(p_rif=dp.p_nom, Q0=dp.Q_perdite_prz)
    annotation (Placement(transformation(extent={{-452,24},{-408,68}})));
  SeaCore.Controls.SGLevelController regLivello[2](each livello_rif=dgv.livello_nom)
    annotation (Placement(transformation(extent={{68,-128},{32,-92}})));
  SeaCore.Controls.TGSpeedController regVelocita[2](each w_rif=dr.w_TG, each statismo=dr.statismo)
    annotation (Placement(transformation(extent={{34,106},{6,134}})));
  SeaCore.Controls.FrequencyController regFrequenza(w_rif=dr.w_TG)
    annotation (Placement(transformation(extent={{89,99},{61,127}})));
  SeaCore.Controls.Protections protezioni
    annotation (Placement(transformation(extent={{-508,-88},{-472,-52}})));
  Modelica.Blocks.Sources.BooleanExpression pompe[2](y={time < t_perdita_pompa[k] for k in 1:2})
    "Power supply of the primary pumps"
    annotation (Placement(transformation(extent={{-432,-45},{-408,-31}})));
  Modelica.Blocks.Sources.BooleanConstant scattoTurbine(k=false)
    annotation (Placement(transformation(extent={{-548,-89},{-532,-73}})));
  Modelica.Blocks.Logical.Or scram
    annotation (Placement(transformation(extent={{-436,-25},{-414,-3}})));
  Modelica.Blocks.Sources.RealExpression T_media(y=(primario.nocciolo.T_ingresso + primario.nocciolo.T_uscita)/2)
    annotation (Placement(transformation(extent={{-143,182},{-167,198}})));

  // Summary quantities
  SI.Power P_termica = primario.P_termica;
  SI.Power P_turbine = linea[1].W + linea[2].W;
  SI.Power P_elettrica = gen[1].P_elettrica + gen[2].P_elettrica;
  SI.Power P_propulsione = motore[1].P_el + motore[2].P_el;
  SI.Power P_asse = sum(elica.P_asse);
  SI.Frequency f = dr.f_nom*hotel.v/dr.V_nom "Switchboard frequency (proportional to the equivalent voltage)";
  Real apertura_bypass_T[2](each unit="1", each start=0, each fixed=usaBypassTmedia)
    "Bypass opening of train k on the mean-temperature error, after the valve actuator (closes when its TG trips)";
  Real v_nodi = scafo.v_nodi;
  SI.HeatFlowRate Q_mare = linea[1].mare.Q + linea[2].mare.Q "Heat given to the sea";
  SI.Power W_pompe = sum(primario.W_pompe) + alimento[1].W_pompe + alimento[2].W_pompe
    "Pump power given to the fluids";
  SI.Power P_carichi = hotel.P_assorbita + ausiliari.P_assorbita + P_propulsione "Loads on the switchboard";
  SI.Power P_perdite_gen = gen[1].perdite.LossPower + gen[2].perdite.LossPower "Generator losses";
  SI.Mass M_secondario[2] = {gv[k].secondario.M_tot + linea[k].cassa.M + linea[k].separatore.M + linea[k].crossover.M
    + linea[k].condensatore.M + alimento[k].degasatore.M + alimento[k].mantello.M + sum(alimento[k].tubiPreriscaldatore.M)
    for k in 1:2} "Water mass of each train of the steam cycle (closed circuit)";

initial equation
  for j in 1:dn.nAssi loop
    der(asse[j].w) = 0;
  end for;

equation
  if usaBypassTmedia then
    for k in 1:2 loop
      // the TG trip acts on the actuator, not on the opening: the trip depends on the scram, whose when-equation would
      // otherwise sit in a nonlinear loop through the bypass flow (not supported by omc, A-NUM-18)
      T_bypass*der(apertura_bypass_T[k]) = (if scattoTG[k] then 0 else min(1, max(0, (T_media.y
        - regBarre.T_rif_attuale - dT_bypass_inizio)/(dT_bypass_pieno - dT_bypass_inizio)))*min(1, max(0, (gv[k].p_vapore
        - p_limite_inizio)/dp_consenso_bypass))) - apertura_bypass_T[k];
    end for;
  else
    apertura_bypass_T = zeros(2);
  end if;
  // Primary and SGs
  connect(gv[1].heatPorts_primario, primario.heatPorts_gv1)
    annotation (Line(points={{-185,0},{-215,0},{-215,34},{-250,34}}, color={191,0,0}, thickness=0.5));
  connect(gv[2].heatPorts_primario, primario.heatPorts_gv2)
    annotation (Line(points={{-185,0},{-215,0},{-215,-14},{-250,-14}}, color={191,0,0}, thickness=0.5));
  connect(pompe.y, primario.pompa_accesa)
    annotation (Line(points={{-406.8,-38},{-355,-38}}, color={255,0,255}, thickness=0.25));
  if usaBloccoEstrazione then
    connect(regBarre.z_cmd, bloccoEstrazione.z_cmd_in)
      annotation (Line(points={{-256.4,150},{-284.6,150}}, color={0,0,127}, thickness=0.25));
    connect(bloccoEstrazione.z_cmd, primario.z_cmd)
      annotation (Line(points={{-315.4,150},{-375,150},{-375,10},{-355,10}}, color={0,0,127}, thickness=0.25));
    connect(bloccoEstrazione.z_cmd, regBarre.z_applicato) "anti-windup on the command after the prohibit (usaAntiWindup)"
      annotation (Line(points={{-315.4,150},{-325,150},{-325,112},{-196,112},{-196,130.8},{-203.6,130.8}}, color={0,0,127}, thickness=0.25));
  else
    connect(regBarre.z_cmd, primario.z_cmd)
      annotation (Line(points={{-256.4,150},{-270,150},{-270,180},{-375,180},{-375,10},{-355,10}}, color={0,0,127}, thickness=0.25));
    connect(regBarre.z_cmd, regBarre.z_applicato) "nothing downstream: no tracking (usaAntiWindup)"
      annotation (Line(points={{-256.4,150},{-262,150},{-262,118},{-199,118},{-199,130.8},{-203.6,130.8}}, color={0,0,127}, thickness=0.25));
  end if;
  connect(T_media.y, regBarre.T_media)
    annotation (Line(points={{-168.2,190},{-184,190},{-184,169.2},{-203.6,169.2}}, color={0,0,127}, thickness=0.25));
  connect(caricoTurbine.y, filtroCarico.u)
    annotation (Line(points={{-123.2,155},{-143,155}}, color={0,0,127}, thickness=0.25));
  connect(filtroCarico.y, regBarre.carico)
    annotation (Line(points={{-166,155},{-180,155},{-180,153.84},{-203.6,153.84}}, color={0,0,127}, thickness=0.25));
  regPressione.p = primario.p_prz;
  connect(regPressione.Q_riscaldatori, primario.Q_riscaldatori)
    annotation (Line(points={{-405.8,57},{-380.4,57},{-380.4,58},{-355,58}}, color={0,0,127}, thickness=0.25));
  connect(regPressione.apertura_spray, primario.apertura_spray)
    annotation (Line(points={{-405.8,35},{-380.4,35},{-380.4,34},{-355,34}}, color={0,0,127}, thickness=0.25));
  connect(scram_manuale, scram.u1)
    annotation (Line(points={{-495,-14},{-438.2,-14}}, color={255,0,255}, thickness=0.25));
  connect(protezioni.scram, scram.u2)
    annotation (Line(points={{-470.2,-70},{-452,-70},{-452,-22.8},{-438.2,-22.8}}, color={255,0,255}, thickness=0.25));
  connect(scram.y, primario.scram_manuale)
    annotation (Line(points={{-412.9,-14},{-355,-14}}, color={255,0,255}, thickness=0.25));
  protezioni.p_prz = primario.p_prz;
  connect(scattoTurbine.y, protezioni.scatto_turbine)
    annotation (Line(points={{-531.2,-81},{-520.5,-81},{-520.5,-80.8},{-509.8,-80.8}}, color={255,0,255}, thickness=0.25));
  for k in 1:2 loop
    protezioni.livello_gv[k] = gv[k].livello;
    // Steam cycle
    connect(gv[k].port_vapore, linea[k].port_vapore)
      annotation (Line(points={{-150,50},{-150,60},{-90,60}}, color={0,127,255}, thickness=0.5));
    connect(linea[k].port_condensa, alimento[k].port_condensa)
      annotation (Line(points={{-10,-20},{-10,-65}}, color={0,127,255}, thickness=0.5));
    connect(linea[k].port_drenaggio, alimento[k].ports_drenaggi[1])
      annotation (Line(points={{-70,-20},{-70,-65}}, color={0,127,255}, thickness=0.5));
    connect(linea[k].port_spillamento_pre, alimento[k].port_spillamento_pre)
      annotation (Line(points={{-50,-20},{-50,-65}}, color={0,127,255}, thickness=0.5));
    connect(linea[k].port_spillamento_dea, alimento[k].port_spillamento_dea)
      annotation (Line(points={{-30,-20},{-30,-65}}, color={0,127,255}, thickness=0.5));
    connect(alimento[k].port_alimento, gv[k].port_alimento)
      annotation (Line(points={{-90,-110},{-150,-110},{-150,-50}}, color={0,127,255}, thickness=0.5));
    connect(m_mare.y, linea[k].m_mare)
      annotation (Line(points={{-46.2,165},{-25,165},{-25,85}}, color={0,0,127}, thickness=0.25));
    connect(T_mare.y, linea[k].T_mare)
      annotation (Line(points={{-46.2,195},{-5,195},{-5,85}}, color={0,0,127}, thickness=0.25));
    regLivello[k].livello = gv[k].livello;
    regLivello[k].portata_vapore = gv[k].secondario.q_s "All the steam leaving the SG (turbine and bypass)";
    connect(regLivello[k].portata_alimento, alimento[k].portata_richiesta)
      annotation (Line(points={{30.2,-110},{15,-110}}, color={0,0,127}, thickness=0.25));
    // Turbogenerators
    connect(linea[k].flange, rotore[k].flange_a)
      annotation (Line(points={{10,30},{25,30}}, color={0,0,0}, thickness=0.5));
    connect(rotore[k].flange_b, gen[k].flange)
      annotation (Line(points={{55,30},{70,30}}, color={0,0,0}, thickness=0.5));
    connect(gen[k].p, interruttoreTG[k].p)
      annotation (Line(points={{110,38},{123,38}}, color={0,0,255}, thickness=0.5));
    connect(interruttoreTG[k].n, hotel.p)
      annotation (Line(points={{143,38},{155,38},{155,-60},{195,-60},{195,-85}}, color={0,0,255}, thickness=0.5));
    interruttoreTG[k].control = apertoTG[k];
    connect(gen[k].n, massa.p)
      annotation (Line(points={{90,10},{90,-130},{440,-130},{440,-134}}, color={0,0,255}, thickness=0.5));
    regVelocita[k].w = rotore[k].w;
    connect(regFrequenza.correzione, regVelocita[k].correzione)
      annotation (Line(points={{59.6,113},{35.4,113}}, color={0,0,127}, thickness=0.25));
    linea[k].apertura = max(0, chiusuraRapida[k].y*regVelocita[k].apertura);
    linea[k].apertura_bypass = if usaBypassTmedia then max(min(1, max(0, (gv[k].p_vapore - p_bypass)/0.5e6)),
      apertura_bypass_T[k]) else min(1, max(0, (gv[k].p_vapore - p_bypass)/0.5e6))
      "On the mean temperature only with the TG in service";
    // Propulsion
    connect(motore[k].p, hotel.p)
      annotation (Line(points={{210,40},{180,40},{180,-60},{195,-60},{195,-85}}, color={0,0,255}, thickness=0.5));
    connect(motore[k].n, massa.p)
      annotation (Line(points={{210,20},{168,20},{168,-130},{440,-130},{440,-134}}, color={0,0,255}, thickness=0.5));
    connect(w_asse_rif, motore[k].w_rif)
      annotation (Line(points={{218,235},{218,52}}, color={0,0,127}, thickness=0.25));
    connect(gestionePotenza.y, motore[k].limite)
      annotation (Line(points={{254.6,105},{230,105},{230,52}}, color={0,0,127}, thickness=0.25));
    connect(motore[k].asse, asse[min(k, dn.nAssi)].flange_a)
      annotation (Line(points={{250,30},{273,30}}, color={0,0,0}, thickness=0.5));
  end for;
  connect(motore[1].tau_richiesta, motore[2].tau_rif) "Tandem only (the input exists only in the follower)"
    annotation (Line(points={{246,52},{246,60},{238,60},{238,52}}, color={0,0,127}, thickness=0.25));
  for j in 1:dn.nAssi loop
    connect(asse[j].flange_b, elica[j].asse)
      annotation (Line(points={{297,30},{311,30}}, color={0,0,0}, thickness=0.5));
    connect(elica[j].scafo, scafo.flange)
      annotation (Line(points={{339,30},{360,30}}, color={0,127,0}, thickness=0.25));
  end for;
  regFrequenza.w = 2*Modelica.Constants.pi*f;
  for k in 1:2 loop
    when scattoTG[k] and gen[k].P_elettrica < 1e5 then
      apertoTG[k] = true;
    end when;
  end for;
  logica.f = f;
  logica.scram = scram.y or primario.nocciolo.protezioni.scram "Also the scrams generated by the core (power, temperature, flow)";
  connect(logica.avvio_diesel, diesel.avvio)
    annotation (Line(points={{307.3,-177.8},{319,-177.8},{319,-100},{311.5,-100}}, color={255,0,255}, thickness=0.25));
  connect(diesel.p, hotel.p)
    annotation (Line(points={{295,-85},{295,-60},{195,-60},{195,-85}}, color={0,0,255}, thickness=0.5));
  connect(diesel.n, massa.p)
    annotation (Line(points={{295,-115},{295,-130},{440,-130},{440,-134}}, color={0,0,255}, thickness=0.5));
  connect(P_hotel_attuale.y, hotel.P_in)
    annotation (Line(points={{206.2,-170},{219,-170},{219,-100},{211.5,-100}}, color={0,0,127}, thickness=0.25));
  connect(comandoArresto.y, chiusuraRapida.u)
    annotation (Line(points={{84,165},{70.8,165}}, color={0,0,127}, thickness=0.25));
  connect(comandoEmergenza.y, rampaEmergenza.u)
    annotation (Line(points={{301.8,180},{280.8,180}}, color={0,0,127}, thickness=0.25));
  connect(limiteTG.y, rampaTG.u)
    annotation (Line(points={{301.8,145},{280.8,145}}, color={0,0,127}, thickness=0.25));
  connect(hotel.n, massa.p)
    annotation (Line(points={{195,-115},{195,-130},{440,-130},{440,-134}}, color={0,0,255}, thickness=0.5));
  connect(ausiliari.p, hotel.p)
    annotation (Line(points={{245,-85},{245,-60},{195,-60},{195,-85}}, color={0,0,255}, thickness=0.5));
  connect(ausiliari.n, massa.p)
    annotation (Line(points={{245,-115},{245,-130},{440,-130},{440,-134}}, color={0,0,255}, thickness=0.5));
  connect(batteria.p, hotel.p)
    annotation (Line(points={{345,-85},{345,-60},{195,-60},{195,-85}}, color={0,0,255}, thickness=0.5));
  connect(batteria.n, massa.p)
    annotation (Line(points={{345,-115},{345,-130},{440,-130},{440,-134}}, color={0,0,255}, thickness=0.5));
  connect(P_da_livellare.y, gestioneBatteria.P_carichi)
    annotation (Line(points={{363.2,-170},{376,-170},{376,-109},{383.5,-109}}, color={0,0,127}, thickness=0.25));
  connect(batteria.SOC, gestioneBatteria.SOC)
    annotation (Line(points={{361.5,-106},{372.5,-106},{372.5,-100},{383.5,-100}}, color={0,0,127}, thickness=0.25));
  connect(batteria.P_rete, gestioneBatteria.P_rete)
    annotation (Line(points={{361.5,-98.5},{372.5,-98.5},{372.5,-91},{383.5,-91}}, color={0,0,127}, thickness=0.25));
  connect(gestioneBatteria.P_rif, batteria.P_rif)
    annotation (Line(points={{416.5,-100},{425,-100},{425,-76},{368,-76},{368,-91},{361.5,-91}}, color={0,0,127}, thickness=0.25));
  connect(P_ausiliari.y, ausiliari.P_in)
    annotation (Line(points={{256.2,-170},{269,-170},{269,-100},{261.5,-100}}, color={0,0,127}, thickness=0.25));

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Polygon(points={{-95,10},{95,10},{70,-45},{-80,-45},{-95,10}}, lineColor={0,0,0}, fillColor={60,80,120}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-82,45},{-55,10}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-48,40},{-28,10}}, lineColor={0,0,0}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-27,40},{-7,10}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-6,30},{14,10}}, lineColor={0,0,0}, fillColor={255,200,60}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{15,40},{35,10}}, lineColor={0,0,0}, fillColor={255,127,80}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{36,30},{56,10}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{57,22},{77,10}}, lineColor={0,0,0}, fillColor={255,200,60}, fillPattern=FillPattern.Solid),
      Line(points={{-100,-63},{-87.5,-47},{-75,-63},{-62.5,-47},{-50,-63},{-37.5,-47},{-25,-63},{-12.5,-47},{0,-63},{12.5,-47},{25,-63},{37.5,-47},{50,-63},{62.5,-47},{75,-63},{87.5,-47},{100,-63}}, color={0,127,255}, thickness=0.5, smooth=Smooth.Bezier),
      Ellipse(extent={{-10,-8},{14,-32}}, lineColor={0,0,0}, fillColor={255,240,120}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,90},{90,60}}, textColor={0,0,0}, textString="2-loop PWR"),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-560,-200},{460,255}}), graphics={Rectangle(extent={{-555,92},{-245,-95}}, lineColor={255,240,230}, fillColor={255,240,230}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{-549,89},{-444,78}}, textColor={70,70,70}, textString="Reactor and two loops", textStyle={TextStyle.Bold}),
      Rectangle(extent={{-240,92},{12,-195}}, lineColor={232,243,255}, fillColor={232,243,255}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{-234,89},{-114,78}}, textColor={70,70,70}, textString="SGs and steam cycle (x2)", textStyle={TextStyle.Bold}),
      Rectangle(extent={{148,-38},{452,-195}}, lineColor={238,238,252}, fillColor={238,238,252}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{154,-41},{259,-52}}, textColor={70,70,70}, textString="Switchboard and loads", textStyle={TextStyle.Bold}),
      Rectangle(extent={{20,92},{142,-38}}, lineColor={238,238,252}, fillColor={238,238,252}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{26,89},{126,78}}, textColor={70,70,70}, textString="Turbogenerators (x2)", textStyle={TextStyle.Bold}),
      Rectangle(extent={{20,-44},{142,-195}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{26,-47},{136,-58}}, textColor={70,70,70}, textString="Feedwater control (x2)", textStyle={TextStyle.Bold}),
      Rectangle(extent={{162,92},{452,-18}}, lineColor={233,246,233}, fillColor={233,246,233}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{168,89},{218,78}}, textColor={70,70,70}, textString="Propulsion", textStyle={TextStyle.Bold}),
      Rectangle(extent={{-395,250},{-85,100}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{-389,247},{-314,236}}, textColor={70,70,70}, textString="Reactor control", textStyle={TextStyle.Bold}),
      Rectangle(extent={{-78,250},{142,100}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{-72,247},{3,236}}, textColor={70,70,70}, textString="Turbine control", textStyle={TextStyle.Bold}),
      Rectangle(extent={{244,218},{452,94}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{250,215},{330,204}}, textColor={70,70,70}, textString="Power management", textStyle={TextStyle.Bold}),
      Line(points={{150,-60},{350,-60}}, color={0,0,255}, thickness=2),
      Line(points={{6,120},{-70,120},{-70,91}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash)}),
    Documentation(info="<html>
<p>Complete chain: core → two-loop primary → 2 SGs → 2 trains of the steam cycle (one TG each) → equivalent
switchboard → 2 propulsion motors → propellers → hull; hotel and auxiliary loads on the switchboard.
Controls: rods on the mean temperature, pressure (heaters and spray), three-element SG level, TG speed
(droop) with secondary frequency control; protections connected to the core scram; low-steam-pressure limiter on the
propulsion (A-CTL-17).</p>
<p>Initialization: primary, SGs and propulsion at steady state; steam cycle from the start values. The first minutes are
a settling.</p>
</html>"));
end LoopPWRShip;
