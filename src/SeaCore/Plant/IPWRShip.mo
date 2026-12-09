within SeaCore.Plant;
model IPWRShip
  "Complete turbo-electric ship with the iPWR: 180 MWt, integral primary, 2 once-through SGs, 2 TGs, switchboard, 1 or 2 shafts, controls without level"
  import Modelica.Units.SI;
  replaceable package Medium = Modelica.Media.Water.StandardWater;

  parameter SeaCore.Primary.Data.IntegralPrimary dp = SeaCore.Primary.Data.IntegralPrimary();
  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator dgv =
    SeaCore.SteamGenerator.Data.HelicalSteamGenerator();
  parameter SeaCore.SteamGenerator.Data.PRHRS dprhrs = SeaCore.SteamGenerator.Data.PRHRS()
    "Passive residual heat removal (A-SG-09)";
  parameter SeaCore.Secondary.Data.SecondaryIPWR ds = SeaCore.Secondary.Data.SecondaryIPWR();
  parameter SeaCore.Electrical.Data.Grid dr = SeaCore.Electrical.Data.Grid();
  parameter SeaCore.Propulsion.Data.Ship dn = SeaCore.Propulsion.Data.ContainerShip();
  parameter SI.Velocity v_start = dn.v_nom "Initial ship speed";
  parameter SI.Power P_hotel = dn.P_hotel "Hotel loads";
  parameter SI.Time t_scatto_TG[2] = {1e9, 1e9} "Times of the manual trip of each TG (scenarios)";
  parameter SI.Time t_perdita_pompa[dp.nPompe] = fill(1e9, dp.nPompe) "Times of the loss of the primary pumps (scenarios)";

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  // External commands
  Modelica.Blocks.Interfaces.RealInput w_asse_rif(unit="rad/s") "Telegraph: requested shaft speed";
  Modelica.Blocks.Interfaces.BooleanInput scram_manuale;

  // Reactor, integral primary and once-through SGs
  parameter Real S_neutroni(unit="1/s") = 1.65e-3
    "Normalised neutron source: with the reactor shut down (rho = -3.3 %, Blackout) n stays at about 1e-6 instead of
    decaying to 1e-9, where the kinetics became numerical noise and DASSL stopped (L-03, 2026-10-02); at power
    it is equivalent to -3.3e-8 of reactivity";
  SeaCore.Primary.IntegralPrimary primario(redeclare package Medium = Medium, dp=dp, dgv=dgv,
    scambioGV=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter, nocciolo(cinetica(S=S_neutroni)));
  // The SGs start from the steady-state profile of the design point (A-NUM-09): the primary initialises at steady state
  // against them; the steam cycle starts from the start values and settles in the first minutes.
  replaceable model SGModule = SeaCore.SteamGenerator.HelicalSteamGeneratorQS(m=4)
    constrainedby SeaCore.SteamGenerator.Interfaces.OnceThroughModule
    "Once-through SG module: quasi-static with 80 sub-nodes (default, A-SG-12) or finite volume (reference)"
    annotation (choicesAllMatching=true);
  SGModule gv[2](redeclare each package Medium = Medium,
    each d=dgv, each n=dp.nNodi_gv, each h_start_tubi=dgv.h_tubi_regime, each T_parete_start_nodi=dgv.T_parete_regime,
    r_ingresso={{0, dp.y_gv, dp.z_gv_basso}, {0, -dp.y_gv, dp.z_gv_basso}}) "SG modules (one per sector and per TG)";
  parameter Boolean prhrsEquivalente = true
    "true: PRHRS as a heat sink on the primary side (needed with the quasi-static SG, A-SG-13); false: fluid circuit"
    annotation (Evaluate=true);
  parameter Boolean usaPRHRS = true
    "true: PRHRS in the two modules (scenarios with a possible scram); false: no PRHRS, the ship runs faster (A-NUM-13)"
    annotation (Evaluate=true);
  SeaCore.SteamGenerator.PRHRS prhrs[2](redeclare each package Medium = Medium, each d=dprhrs,
    r_vapore={gv[k].r_uscita for k in 1:2}, r_ritorno={gv[k].r_ingresso for k in 1:2}, each p_start=dgv.p_vapore) if usaPRHRS and not prhrsEquivalente
    "PRHRS as SMART, one train per module: on scram natural circulation to the tank (A-SG-09, A-CTL-15)";
  SeaCore.ThermalHydraulics.Volume collettore[2](redeclare each package Medium = Medium, each nPorts=3,
    each V=0.05, r={gv[k].r_ingresso for k in 1:2}, each m_flow_small=0.01*dgv.m_vapore,
    each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart,
    each p_start=dgv.p_vapore + 3e5, each T_start=dgv.T_alimento)
    "Inlet header of each module (feedwater from the MFIV, PRHRS return, tubes): with a connection node
    without volume the mixing at zero PRHRS flow entered the nonlinear system of the feedwater (7.9 M
    solutions in 100 s, ship 1.8 times slower, profile of 2026-09-30; A-NUM-12)";
  SeaCore.SteamGenerator.EquivalentPRHRS prhrsEq[2](each d=dprhrs, each n=dp.nNodi_gv)
    if usaPRHRS and prhrsEquivalente "Equivalent PRHRS (heat sink on the primary side of the SGs)";
  Modelica.Fluid.Valves.ValveLinear mfiv[2](redeclare each package Medium = Medium, each dp_nominal=2e4,
    each m_flow_nominal=dgv.m_vapore) "Main feedwater isolation valves (closed with the PRHRS)";
  Modelica.Blocks.Sources.RealExpression comandoMFIV[2](y={if isolato_int[k] then 1e-4 else 1 for k in 1:2});
  Modelica.Blocks.Continuous.FirstOrder manovraMFIV[2](each T=dprhrs.T_valvole,
    each initType=Modelica.Blocks.Types.Init.InitialOutput, each y_start=1);
  Modelica.Blocks.Sources.BooleanExpression segnalePRHRS(y=scram.y or primario.nocciolo.protezioni.scram)
    "PRHRS signal with every scram (A-CTL-15)";
  Boolean isolato[2] = isolato_int
    "Main steam and feedwater isolated (PRHRS in service): turbine and bypass valves closed (MSIV), MFIV closed";

  // Steam cycle (one train per SG); the secondary starts from the start values and reaches steady state
  SeaCore.Secondary.Components.TurbineLine linea[2](redeclare each package Medium = Medium, each ds=ds,
    cassa(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    crossover(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    separatore(each regimeIniziale=false), condensatore(each regimeIniziale=false));
  SeaCore.Secondary.Components.FeedwaterSystem alimento[2](redeclare each package Medium = Medium, each ds=ds,
    degasatore(each regimeIniziale=false), mantello(each regimeIniziale=false),
    tubiPreriscaldatore(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    pompaCondensa(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    pompaAlimento(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart));
  Modelica.Blocks.Sources.Constant m_mare(k=ds.m_mare);
  Modelica.Blocks.Sources.Constant T_mare(k=ds.T_mare);

  // Turbogenerators and switchboard
  Modelica.Mechanics.Rotational.Components.Inertia rotore[2](each J=dr.J_TG, each w(start=dr.w_TG, fixed=true));
  SeaCore.Electrical.Components.Generator gen[2](each dr=dr);
  Modelica.Electrical.Analog.Basic.Ground massa;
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
    "Battery energy storage on the switchboard";
  SeaCore.Controls.BatteryManagement gestioneBatteria(E_nom=E_batteria, dP_max=dP_TG_max) if usaBatteria
    "Load levelling: the TGs take the slow part of the load, the battery the rest";
  Modelica.Blocks.Sources.RealExpression P_da_livellare(y=P_propulsione + ausiliari.P_assorbita
    + (if logica.emergenza then P_essenziali else P_hotel)) if usaBatteria
    "Switchboard load levelled by the battery (the braking resistor is left to the frequency)";
  SeaCore.Electrical.Components.PowerLoad hotel(dr=dr, use_P_in=true) "Hotel loads";
  Modelica.Blocks.Sources.RealExpression P_hotel_attuale(y=(if logica.emergenza then P_essenziali else P_hotel)
    + P_resistenza_quadro) "Hotel loads and switchboard braking resistor";
  SI.Power P_resistenza_quadro = if dn.P_resistenza_quadro > 0 then dn.P_resistenza_quadro*min(1, max(0,
    (f - dn.f_resistenza_inizio)/(dn.f_resistenza_fine - dn.f_resistenza_inizio))) else 0
    "Switchboard braking resistor driven by the frequency (container ship: load rejections with a low hotel load)";
  Modelica.Electrical.Analog.Ideal.IdealOpeningSwitch interruttoreTG[2](each Ron=1e-4, each Goff=1e-6)
    "TG breakers (they open on the turbine trip)";
  SeaCore.Electrical.Components.EmergencyDiesel diesel(dr=dr, inParallelo=true)
    "Connected in parallel at zero power: on the TG trip it takes the essential loads";
  Modelica.Blocks.Continuous.FirstOrder chiusuraRapida[2](each T=0.3, each initType=Modelica.Blocks.Types.Init.InitialOutput,
    each y_start=1) "Emergency stop valves of each TG: 1 open, 0 closed";
  Boolean scattoTG[2] = {logica.scatto_turbine or time >= t_scatto_TG[k] for k in 1:2} "Trip of each TG";
  parameter SI.Power P_attesa = 0.05*dgv.Q_nom
    "Maximum power removed by an SG with its TG tripped (hot standby, 5 % of the module): with the constant mean temperature, if the
    SG removes all the reactor power no signal brings it down and the bypass dumps the reactor at full load";
  Real n_servizio = sum(if scattoTG[k] then 0 else 1 for k in 1:2) "Number of TGs in service";
  SI.HeatFlowRate Q_servizio = sum(if scattoTG[k] then 0 else linea[k].valvola.m_flow*regAlimento[k].dh_nom for k in 1:2)
    "Power of the SGs of the TGs in service, estimated from the turbine steam (with gv[k].Q_primario, a sum over all the nodes of the two
    SGs, the numerical Jacobian has a dense row and the ship runs 2.3 times slower: 0.21 against 0.47 times real time)";
  Modelica.Blocks.Sources.RealExpression erroreTmedia(y=T_media.y - regBarre.T_rif_attuale)
    "Mean temperature minus the reference in use, for the feedwater runback";
  Modelica.Blocks.Sources.RealExpression comandoArresto[2](y={if scattoTG[k] then 0 else 1 for k in 1:2});
  SeaCore.Controls.EmergencyLogic logica;
  discrete Boolean apertoTG[2](each start=false, each fixed=true)
    "TG breakers open: sequential trip, after the trip they open on reverse power (no overspeed)";
  SeaCore.Electrical.Components.PowerLoad ausiliari(dr=dr, use_P_in=true)
    "Primary and secondary pumps, pressurizer heaters";
  Modelica.Blocks.Sources.RealExpression P_ausiliari(y=(primario.W_pompe + alimento[1].W_pompe
    + alimento[2].W_pompe)/0.95 + primario.pressurizzatore.Q_riscaldatori) "Motor efficiency 0.95";

  // Propulsion
  SeaCore.Propulsion.Components.PropulsionMotor motore[2](each dn=dn, each dr=dr, each use_limite=true,
    use_tau_rif={false, dn.nAssi == 1}) "Propulsion motors (one per shaft, or in tandem on one shaft: motor 2 follows motor 1)";
  parameter SI.Power P_TG_disponibile = 29e6 "Electrical power of a TG with both TGs in service (2 x 50 %)";
  parameter SI.Power P_TG_singolo = 27.5e6
    "Electrical power of the only TG in service: half of the nominal load of 55 MW, i.e. what its SG module can
    superheat at the design flow (with 29 MW the remaining TG overfed the module, A-CTL-14; decision of
    2026-10-01: with both TGs P_TG_disponibile applies, otherwise the steady state at the design speed would be limited)";
  Modelica.Blocks.Sources.RealExpression limiteTG(y=min(1, max(0, (if n_servizio > 1.5 then 2*P_TG_disponibile
    else n_servizio*P_TG_singolo) - P_hotel - 1.5e6)/(2*dn.P_motore))) "Propulsion allowed by the TGs in service";
  Modelica.Blocks.Nonlinear.SlewRateLimiter rampaTG(Rising=1/60, Falling=-1/10,
    initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=1) "Shedding of the propulsion load in 10 s";
  parameter Boolean usaLimitePressione = true
    "Low-steam-pressure limiter on the propulsion (A-CTL-17); false only for the sensitivity case without it";
  parameter SI.AbsolutePressure p_limite_inizio = 4.8e6
    "Steam pressure below which the propulsion power is reduced (below the steam pressure of every SG in service outside the crash stop, A-CTL-17)";
  parameter SI.AbsolutePressure p_limite_zero = 4.3e6
    "Steam pressure at which the propulsion power is zero (above the 4.2 MPa low-steam-pressure trip of SMART, REF-30)";
  Real limitePressione(unit="1") = if usaLimitePressione then min({if scattoTG[k] or isolato[k] then 1 else min(1, max(0,
    (gv[k].p_vapore - p_limite_zero)/(p_limite_inizio - p_limite_zero))) for k in 1:2}) else 1
    "Propulsion allowed by the steam pressure of the SG modules of the TGs in service (tripped or isolated modules excluded)";
  Modelica.Blocks.Sources.RealExpression gestionePotenza(y=rampaEmergenza.y*min({rampaTG.y, min(1, max(0, (f - 58)/(59.5 - 58))),
    limitePressione}))
    "Power management: the propulsion gives up power below 59.5 Hz or below 4.8 MPa of steam; in an emergency it goes
    to zero in 30 s";
  Modelica.Blocks.Sources.RealExpression comandoEmergenza(y=if logica.emergenza then 0 else 1);
  Modelica.Blocks.Nonlinear.SlewRateLimiter rampaEmergenza(Rising=1, Falling=-1/30,
    initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=1) "Propulsion reduction in 30 s";
  Modelica.Mechanics.Rotational.Components.Inertia asse[dn.nAssi](each J=dn.J_asse, each w(start=dn.w_nom));
  SeaCore.Propulsion.Components.Propeller elica[dn.nAssi](each dn=dn);
  SeaCore.Propulsion.Components.Hull scafo(dn=dn, v_start=v_start);

  // Controls
  parameter Boolean usaBloccoEstrazione = false
    "true: regulating-rod withdrawal prohibit on high start-up rate (Controls.RodWithdrawalBlock, REF-105)"
    annotation (Evaluate=true);
  parameter Boolean usaAntiWindup = false
    "true: anti-windup of the rod controller on the command after the withdrawal prohibit (Controls.PIAntiWindup, A-CTL-21)"
    annotation (Evaluate=true);
  parameter Boolean usaMismatch = false
    "true: power-mismatch channel of the rod controller (steam flow - reactor power through a rate compensation, REF-57, REF-63, A-CTL-22)"
    annotation (Evaluate=true);
  Modelica.Blocks.Sources.RealExpression vaporeRel(y=-(gv[1].port_vapore.m_flow + gv[2].port_vapore.m_flow)/(2*dgv.m_vapore))
    if usaMismatch "Total steam flow per unit of the design flow";
  Modelica.Blocks.Sources.RealExpression potenzaRel(y=primario.nocciolo.n) if usaMismatch
    "Reactor power per unit (neutron flux)";
  SeaCore.Controls.RodWithdrawalBlock bloccoEstrazione(n=primario.nocciolo.n, z=primario.nocciolo.barre.z)
    if usaBloccoEstrazione "Rod withdrawal prohibit on high start-up rate";
  SeaCore.Controls.MeanTemperatureController regBarre(z_start=primario.z_barre_start, usaAntiWindup=usaAntiWindup, usaMismatch=usaMismatch, programma=false, usaCorrezione=true)
    "Constant mean temperature at 295 °C (as the B&W once-through SGs; the 280-295 °C programme of the reference left the primary
    too cold to superheat with a single TG at full load), raised by the superheat limiter";
  SeaCore.Controls.SuperheatController regSurriscaldamento;
  Modelica.Blocks.Sources.RealExpression surriscaldamento(y=if n_servizio > 0 then min({if scattoTG[k] then 1e3
    else gv[k].surriscaldamento for k in 1:2}) else regSurriscaldamento.surriscaldamento_rif)
    "Minimum over the SGs of the TGs in service; with all TGs tripped the threshold itself (controller frozen)";
  SeaCore.Controls.PressureController regPressione(p_rif=dp.p_nom, Q0=dp.Q_perdite_prz);
  SeaCore.Controls.FeedwaterControllerOT regAlimento[2](each p_rif=dgv.p_vapore, each usaSeguiPotenza=true,
    each usaLimiteSurriscaldamento=true, each m_progetto=dgv.m_vapore)
    "Feedwater of the once-through SGs: load demand + PI on the steam pressure, cross-limit with the power";
  SeaCore.Controls.TGSpeedController regVelocita[2](each w_rif=dr.w_TG, each statismo=dr.statismo);
  SeaCore.Controls.FrequencyController regFrequenza(w_rif=dr.w_TG);
  SeaCore.Controls.ProtectionsIPWR protezioni(usaInibizione=true)
    "Low superheat inhibited on the module of the tripped TG (steam only to the bypass)";
  Modelica.Blocks.Sources.BooleanExpression tgScattato[2](y=scattoTG) "Tripped TGs, for the protections";
  Modelica.Blocks.Sources.BooleanExpression pompe[dp.nPompe](y={time < t_perdita_pompa[k] for k in 1:dp.nPompe})
    "Power supply of the primary pumps";
  Modelica.Blocks.Sources.BooleanConstant scattoTurbine(k=false);
  Modelica.Blocks.Logical.Or scram;
  Modelica.Blocks.Sources.RealExpression T_media(y=(primario.nocciolo.T_ingresso + primario.nocciolo.T_uscita)/2);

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
  SI.Power W_pompe = primario.W_pompe + alimento[1].W_pompe + alimento[2].W_pompe
    "Pump power given to the fluids";
  SI.Power P_carichi = hotel.P_assorbita + ausiliari.P_assorbita + P_propulsione "Loads on the switchboard";
  SI.Power P_perdite_gen = gen[1].perdite.LossPower + gen[2].perdite.LossPower "Generator losses";
  SI.Mass M_secondario[2] = {gv[k].M_secondario + M_prhrs_int[k] + linea[k].cassa.M + linea[k].separatore.M + linea[k].crossover.M
    + linea[k].condensatore.M + alimento[k].degasatore.M + alimento[k].mantello.M + sum(alimento[k].tubiPreriscaldatore.M)
    for k in 1:2} "Water mass of each train of the steam cycle (closed circuit)";

protected
  Modelica.Blocks.Interfaces.BooleanInput isolato_int[2] "PRHRS valves open (false without PRHRS)";
  Modelica.Blocks.Interfaces.RealInput M_prhrs_int[2](each unit="kg") "Mass of the PRHRS circuit (0 without PRHRS)";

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
  // Primary and SGs (counter-flow: node i of the shell from the top, node nNodi_gv + 1 - i of the tubes from the bottom)
  for i in 1:dp.nNodi_gv loop
    connect(primario.heatPorts_gv1[i], gv[1].heatPorts_primario[dp.nNodi_gv + 1 - i]);
    connect(primario.heatPorts_gv2[i], gv[2].heatPorts_primario[dp.nNodi_gv + 1 - i]);
    connect(primario.heatPorts_gv1[i], prhrsEq[1].ports[i]);
    connect(primario.heatPorts_gv2[i], prhrsEq[2].ports[i]);
  end for;
  connect(surriscaldamento.y, regSurriscaldamento.surriscaldamento);
  connect(regSurriscaldamento.dT_rif, regBarre.correzione);
  connect(pompe.y, primario.pompa_accesa);
  if usaBloccoEstrazione then
    connect(regBarre.z_cmd, bloccoEstrazione.z_cmd_in);
    connect(bloccoEstrazione.z_cmd, primario.z_cmd);
    connect(bloccoEstrazione.z_cmd, regBarre.z_applicato) "anti-windup on the command after the prohibit (usaAntiWindup)";
  else
    connect(regBarre.z_cmd, primario.z_cmd);
    connect(regBarre.z_cmd, regBarre.z_applicato) "nothing downstream: no tracking (usaAntiWindup)";
  end if;
  connect(T_media.y, regBarre.T_media);
  connect(vaporeRel.y, regBarre.vapore);
  connect(potenzaRel.y, regBarre.potenza);
  regPressione.p = primario.p_prz;
  connect(regPressione.Q_riscaldatori, primario.Q_riscaldatori);
  connect(regPressione.apertura_spray, primario.apertura_spray);
  connect(scram_manuale, scram.u1);
  connect(protezioni.scram, scram.u2);
  connect(scram.y, primario.scram_manuale);
  protezioni.p_prz = primario.p_prz;
  connect(scattoTurbine.y, protezioni.scatto_turbine);
  connect(tgScattato.y, protezioni.inibito);
  for k in 1:2 loop
    protezioni.surriscaldamento_gv[k] = gv[k].surriscaldamento;
    // Steam cycle
    connect(gv[k].port_vapore, linea[k].port_vapore);
    connect(linea[k].port_condensa, alimento[k].port_condensa);
    connect(linea[k].port_drenaggio, alimento[k].ports_drenaggi[1]);
    connect(linea[k].port_spillamento_pre, alimento[k].port_spillamento_pre);
    connect(linea[k].port_spillamento_dea, alimento[k].port_spillamento_dea);
    connect(alimento[k].port_alimento, mfiv[k].port_a);
    connect(mfiv[k].port_b, collettore[k].ports[1]);
    connect(collettore[k].ports[3], gv[k].port_alimento);
    connect(comandoMFIV[k].y, manovraMFIV[k].u);
    connect(manovraMFIV[k].y, mfiv[k].opening);
    connect(gv[k].port_vapore, prhrs[k].port_vapore);
    connect(prhrs[k].port_ritorno, collettore[k].ports[2]);
    connect(segnalePRHRS.y, prhrs[k].attivo);
    connect(prhrs[k].aperto, isolato_int[k]);
    connect(prhrs[k].M_circuito, M_prhrs_int[k]);
    connect(segnalePRHRS.y, prhrsEq[k].attivo);
    connect(prhrsEq[k].aperto, isolato_int[k]);
    connect(prhrsEq[k].M_circuito, M_prhrs_int[k]);
    if not usaPRHRS then
      isolato_int[k] = false;
      M_prhrs_int[k] = 0;
    end if;
    connect(m_mare.y, linea[k].m_mare);
    connect(T_mare.y, linea[k].T_mare);
    regAlimento[k].p_vapore = gv[k].p_vapore;
    regAlimento[k].portata_richiesta = (linea[k].valvola.m_flow + linea[k].bypass.m_flow)*dgv.p_vapore/gv[k].p_vapore
      "Demand: steam admitted to the turbine and the bypass scaled to the reference pressure (the valves are nearly
      choked, flow about proportional to the pressure): it depends on the openings, not on the feedwater";
    regAlimento[k].potenza_disponibile = if scattoTG[k] then min(P_attesa, max(0, primario.P_termica - Q_servizio)/max(1,
      2 - n_servizio)) else if n_servizio < 1.5 then max(primario.P_termica, linea[k].valvola.m_flow*regAlimento[k].dh_nom)
      else primario.P_termica/2
      "Priority to the SGs of the TGs in service; to the SGs of the tripped TGs (steam to the bypass) only the residual power, at most
      that of hot standby. For a TG in service at least the power of the turbine steam: on the trip of the other TG the
      reactor falls fast (170 -> 37 MW in 35 s) and the limit on the reactor power alone cut the feedwater below
      the steam drawn by the remaining TG, emptying the module (ScattoTurbinaIPWR, 2026-10-01); against excess feedwater
      the superheat limit and the design cap remain. Only with one TG in service: with both the steam
      term let the primary overcool at the reversal of the motors (CrashStopIPWR, overpower scram
      at 119 %, 2026-10-02)";
    connect(erroreTmedia.y, regAlimento[k].errore_Tmedia);
    regAlimento[k].surriscaldamento = gv[k].surriscaldamento;
    regAlimento[k].seguiPotenza = scattoTG[k] "Runback: turbine tripped, feedwater on the reactor power";
    alimento[k].portata_richiesta = if isolato[k] then 0 else regAlimento[k].portata_alimento
      "With the feedwater isolated the pump does not follow the demand (minimum-flow recirculation)";
    // Turbogenerators
    connect(linea[k].flange, rotore[k].flange_a);
    connect(rotore[k].flange_b, gen[k].flange);
    connect(gen[k].p, interruttoreTG[k].p);
    connect(interruttoreTG[k].n, hotel.p);
    interruttoreTG[k].control = apertoTG[k];
    connect(gen[k].n, massa.p);
    regVelocita[k].w = rotore[k].w;
    connect(regFrequenza.correzione, regVelocita[k].correzione);
    linea[k].apertura = if isolato[k] then 0 else max(0, chiusuraRapida[k].y*regVelocita[k].apertura);
    linea[k].apertura_bypass = if isolato[k] then 0 else if usaBypassTmedia then max(min(1, max(0, (gv[k].p_vapore
      - p_bypass)/0.5e6)), apertura_bypass_T[k]) else min(1, max(0, (gv[k].p_vapore - p_bypass)/0.5e6))
      "MSIV: with the PRHRS in service the bypass is isolated too; on the mean temperature only with the TG in service
      (the module of a tripped TG is held at hot standby, A-CTL-13)";
    // Propulsion
    connect(motore[k].p, hotel.p);
    connect(motore[k].n, massa.p);
    connect(w_asse_rif, motore[k].w_rif);
    connect(gestionePotenza.y, motore[k].limite);
    connect(motore[k].asse, asse[min(k, dn.nAssi)].flange_a);
  end for;
  connect(motore[1].tau_richiesta, motore[2].tau_rif) "Tandem only (the input exists only in the follower)";
  for j in 1:dn.nAssi loop
    connect(asse[j].flange_b, elica[j].asse);
    connect(elica[j].scafo, scafo.flange);
  end for;
  regFrequenza.w = 2*Modelica.Constants.pi*f;
  for k in 1:2 loop
    when scattoTG[k] and gen[k].P_elettrica < 1e5 then
      apertoTG[k] = true;
    end when;
  end for;
  logica.f = f;
  logica.scram = scram.y or primario.nocciolo.protezioni.scram "Also the scrams generated by the core (power, temperature, flow)";
  connect(logica.avvio_diesel, diesel.avvio);
  connect(diesel.p, hotel.p);
  connect(diesel.n, massa.p);
  connect(P_hotel_attuale.y, hotel.P_in);
  connect(comandoArresto.y, chiusuraRapida.u);
  connect(comandoEmergenza.y, rampaEmergenza.u);
  connect(limiteTG.y, rampaTG.u);
  connect(hotel.n, massa.p);
  connect(ausiliari.p, hotel.p);
  connect(ausiliari.n, massa.p);
  connect(batteria.p, hotel.p);
  connect(batteria.n, massa.p);
  connect(P_da_livellare.y, gestioneBatteria.P_carichi);
  connect(batteria.SOC, gestioneBatteria.SOC);
  connect(batteria.P_rete, gestioneBatteria.P_rete);
  connect(gestioneBatteria.P_rif, batteria.P_rif);
  connect(P_ausiliari.y, ausiliari.P_in);

  annotation (Documentation(info="<html>
<p>Complete chain of the iPWR (main plant): core → integral primary (chimney, 2 SG sectors, 4 canned-motor
pumps, pressurizer in the head) → 2 once-through helical-tube SGs → 2 trains of the steam cycle with
superheated steam (one TG each) → equivalent switchboard → 2 propulsion motors → propellers → hull. Grid,
propulsion, steam cycle and emergency logic are those of <code>LoopPWRShip</code> (two-loop reference).</p>
<p>Controls without level: SG feedwater on the load demand with PI on the steam pressure and cross-limit
with the reactor power (<code>FeedwaterControllerOT</code>); rods on the constant mean temperature of 295 °C,
raised by the superheat limiter (below 15 K on the SGs of the TGs in service); primary pressure, TG speed and frequency as in the reference;
protections with the low superheat instead of the low SG level (<code>ProtectionsIPWR</code>); low-steam-pressure limiter
on the propulsion (A-CTL-17).</p>
<p>Initialization: primary and propulsion at steady state, SGs from the steady-state profile of the design point, steam cycle
from the start values. The first minutes are a settling.</p>
</html>"));
end IPWRShip;
