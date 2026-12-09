package CrossCheckSC "Benches of the code-to-code verification against TANDEM v1.1: SeaCore side"
  extends Modelica.Icons.Package;

  record ESMR6 "E-SMR, 6 groups (TANDEM Data.Core.Neutronics.SixGroups_ESMR)"
    extends SeaCore.Reactor.Data.Kinetics(
      nGruppi=6,
      beta=605.33e-5,
      a={0.0275, 0.1688, 0.1591, 0.4491, 0.1478, 0.0477},
      lambda={0.0125, 0.0314, 0.1102, 0.3209, 1.328, 3.01},
      Lambda=17.74e-6);
  end ESMR6;

  record ESMR8 "E-SMR, 8 groups (TANDEM Data.Core.Neutronics.EightGroups_ESMR)"
    extends SeaCore.Reactor.Data.Kinetics(
      nGruppi=8,
      beta=717.962e-5,
      a={0.0297, 0.144, 0.0847, 0.1892, 0.3204, 0.1078, 0.0901, 0.0341},
      lambda={0.0125, 0.0283, 0.0425, 0.133, 0.2925, 0.6665, 1.6348, 3.5546},
      Lambda=15.6672e-6);
  end ESMR8;

  model Kinetics "E-SMR point kinetics, 6 and 8 groups, reactivity steps of +0.1 $ and -0.5 $ at t = 1 s"
    SeaCore.Reactor.Components.PointKinetics k6p(dati=ESMR6());
    SeaCore.Reactor.Components.PointKinetics k6n(dati=ESMR6());
    SeaCore.Reactor.Components.PointKinetics k8p(dati=ESMR8());
    SeaCore.Reactor.Components.PointKinetics k8n(dati=ESMR8());
    Modelica.Blocks.Sources.Step r6p(height=0.1*605.33e-5, startTime=1);
    Modelica.Blocks.Sources.Step r6n(height=-0.5*605.33e-5, startTime=1);
    Modelica.Blocks.Sources.Step r8p(height=0.1*717.962e-5, startTime=1);
    Modelica.Blocks.Sources.Step r8n(height=-0.5*717.962e-5, startTime=1);
    Real n6p = k6p.n;
    Real n6n = k6n.n;
    Real n8p = k8p.n;
    Real n8n = k8n.n;
  equation
    connect(r6p.y, k6p.rho);
    connect(r6n.y, k6n.rho);
    connect(r8p.y, k8p.rho);
    connect(r8n.y, k8n.rho);
    annotation (experiment(StartTime=0, StopTime=60, Tolerance=1e-8, Interval=0.01));
  end Kinetics;

  model Xenon "E-SMR kinetics with xenon and an algebraic Doppler feedback (400 K of effective fuel temperature per
    unit power, -2 pcm/K): rod step of -100 pcm at 1 h, 72 h"
    import Modelica.Constants.pi;
    parameter Modelica.Units.SI.Power P0 = 540e6;
    parameter Modelica.Units.SI.Energy wF = 202.509e6*1.60218e-19 "Energy per fission (TANDEM)";
    parameter Modelica.Units.SI.Volume Vfuel = 20064*2*pi*4.05765e-3^2 "Fuel volume (TANDEM: Nf*Ha*pi*Rf^2)";
    parameter Real SigmaF(unit="1/m") = 63.1259758;
    parameter Real phi0(unit="1/(m2.s)") = P0/SigmaF/Vfuel/wF "Nominal flux (TANDEM definition)";
    SeaCore.Reactor.Components.PointKinetics k(dati=ESMR6());
    SeaCore.Reactor.Components.XenonIodine xe(dati=SeaCore.Reactor.Data.Xenon(
        gamma_I=0.0639, gamma_X=0.00237, lambda_I=2.92615e-5, lambda_X=2.10657e-5, sigma_X=2.71e-22,
        nu=2.46261, Sigma_f=SigmaF, phi_nom=phi0));
    Modelica.Blocks.Sources.Step rod(height=-100e-5, startTime=3600);
    parameter Real rhoXe0(unit="1", fixed=false) "Xenon reactivity at the start (reference, as in TANDEM)";
    Real n = k.n;
    Real rhoXe_pcm = (xe.rho_Xe - rhoXe0)*1e5;
    Real rhoD_pcm = -2*400*(n - 1);
  initial equation
    rhoXe0 = xe.rho_Xe;
  equation
    connect(k.n, xe.n);
    k.rho = rod.y + (rhoD_pcm + rhoXe_pcm)*1e-5;
    annotation (experiment(StartTime=0, StopTime=259200, Tolerance=1e-8, Interval=60));
  end Xenon;
  model Core "E-SMR core in SeaCore (Reactor.Core, 10 axial nodes, uniform power, 6 groups, Doppler -2 pcm/K on the
    lumped fuel temperature, moderator -60 pcm/K, no xenon, no decay heat) with imposed flow (3700 kg/s) and inlet
    temperature (300 C), outlet at 15 MPa: inlet temperature step of -5 K at 10 s, rod step of -50 pcm at 300 s.
    Lumped fuel calibrated on the TANDEM steady state (CrossCheckTD.Core): UA = P/(T_Rowlands - T_coolant,mean) with
    979.20 K and 585.85 K; C = UO2 (21 393 kg, 299.7 J/kg K at 700 C) + M5 cladding (4441 kg, 321.7 J/kg K at 330 C)
    with the TANDEM material laws"
    import Modelica.Constants.pi;
    package Medium = Modelica.Media.Water.StandardWater;
    parameter SeaCore.Reactor.Data.Core dn(
      P_nom=540e6,
      f_moderatore=0,
      UA_comb=540e6/(979.20 - 585.85),
      C_comb=21393*299.7 + 4441*321.7,
      p_nom=150e5,
      T_ingresso_nom=573.15,
      T_uscita_nom=597.94,
      m_flow_nom=3700,
      r_ingresso={0, 0, 0},
      r_uscita={0, 0, 2},
      H_attiva=2,
      A_passaggio=21964*(0.012598^2 - pi*4.7498e-3^2),
      dp_nom=22280) "E-SMR (TANDEM Fluid_interface)";
    parameter SeaCore.Reactor.Data.Rods dbarre(v_max=10, banda=1e-3) "Fast positioner: the -50 pcm step in 0.3 ms";
    parameter Real z_dopo(unit="1", fixed=false, start=0.497) "Rod position worth 50 pcm less than at z = 0.5";
    inner Modelica.Fluid.System system;
    inner SeaCore.Environment.ShipMotion nave;
    SeaCore.Reactor.Core nocciolo(redeclare package Medium = Medium, dn=dn, nNodi=10, forma=fill(0.1, 10),
      dcin=ESMR6(), ddec=SeaCore.Reactor.Data.Decay(nGruppi=1, E={0}, lambda={1}),
      dxe=SeaCore.Reactor.Data.Xenon(sigma_X=0), samario=false,
      dfb=SeaCore.Reactor.Data.Feedbacks(alpha_D=-2e-5, alpha_M=-60e-5, Tf_rif=979.20, Tm_rif=585.85),
      dbarre=dbarre, z_barre_start=0.5, n_max=10, T_uscita_max=1000, portata_min=0);
    Modelica.Fluid.Sources.MassFlowSource_T ingresso(redeclare package Medium = Medium, nPorts=1, use_T_in=true,
      m_flow=dn.m_flow_nom);
    Modelica.Fluid.Sources.Boundary_pT uscita(redeclare package Medium = Medium, nPorts=1, p=dn.p_nom,
      T=dn.T_uscita_nom);
    Modelica.Blocks.Sources.Step T_ingresso(height=-5, offset=573.15, startTime=10);
    Modelica.Blocks.Sources.Step z_cmd(height=z_dopo - 0.5, offset=0.5, startTime=300);
    Modelica.Blocks.Sources.BooleanConstant scram(k=false);
    Real n = nocciolo.n;
    Modelica.Units.SI.Temperature T_uscita = nocciolo.T_uscita;
    Modelica.Units.SI.Temperature T_comb = nocciolo.T_combustibile;
    Modelica.Units.SI.Temperature T_mod = nocciolo.T_moderatore;
    Real rho_pcm = (nocciolo.rho_totale)*1e5;
    Real rhoD_pcm = nocciolo.retroazioni.rho_D*1e5;
    Real rhoM_pcm = nocciolo.retroazioni.rho_M*1e5;
  initial equation
    dbarre.W_tot*(z_dopo - sin(2*pi*z_dopo)/(2*pi)) = dbarre.W_tot*0.5 - 50e-5;
  equation
    connect(T_ingresso.y, ingresso.T_in);
    connect(ingresso.ports[1], nocciolo.port_a);
    connect(nocciolo.port_b, uscita.ports[1]);
    connect(z_cmd.y, nocciolo.z_cmd);
    connect(scram.y, nocciolo.scram_manuale);
    annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-6, Interval=0.1));
  end Core;
  model CoreDiff "As Core, with the fuel-coolant conductance from the differential resistance of the TANDEM fuel rod
    between its steady states at n = 1 and n = 1.175 (inlet step of CrossCheckTD.Core: 8.284e-7 K/W, 1.137 times the
    secant resistance of Core, because of the temperature-dependent conductivities of UO2, helium gap and M5
    cladding); the rod step is the independent check"
    extends Core(dn(UA_comb=1/8.284110e-7));
  end CoreDiff;
  model CoreDiffPellet "As CoreDiff, with the heat capacity of the UO2 pellets only (the cladding of TANDEM heats up
    behind the gap, not with the fuel)"
    extends Core(dn(UA_comb=1/8.284110e-7, C_comb=21393*299.7));
  end CoreDiffPellet;
  function zigzag "Corresponding volumes of ThermoPower ShellAndTube for inletTubeAtTop = false, inletShellAtTop = true
    (correspondingVolumesComputation, ThermoPower 3.2 of TANDEM v1.1): side-2 volume facing side-1 volume j"
    input Integer N "Number of volumes (even)";
    output Integer m[N];
  protected
    Integer k;
    Integer c[N];
  algorithm
    k := 1;
    c[1] := k;
    for j in 2:div(N, 2) loop
      k := if mod(j, 2) == 0 then k + 3 else k + 1;
      c[j] := k;
    end for;
    k := if mod(div(N, 2), 2) == 0 then N - 1 else N;
    for j in div(N, 2) + 1:N loop
      c[j] := k;
      k := if mod(j, 2) == 0 then k - 3 else k - 1;
    end for;
    for j in 1:N loop
      m[j] := c[N - j + 1];
    end for;
  end zigzag;

  model NSSS "E-SMR NSSS built with SeaCore: Primary.IntegralPrimary with the E-SMR data, two SG sectors (3 of the 6
    compact SGs of TANDEM each: shell side = gv[k] of IntegralPrimary, Dittus-Boelter; plate wall = PlaneWall;
    channels = Pipe with the constant heat transfer coefficient of TANDEM, 15 kW/m2K), the TANDEM controls copied with
    MSL blocks (Tavg PI with dead zone on the rods, linear heaters and sprays) and the feedwater ramp of
    CrossCheckTD.NSSS (-20 % in 900 s from 1000 s). Core: lumped fuel identified in level 1 (CoreDiffPellet), E-SMR
    kinetics (6 groups), xenon and feedback, no decay heat (absent in TANDEM)"
    import Modelica.Constants.pi;
    import SI = Modelica.Units.SI;
    package Medium = Modelica.Media.Water.StandardWater;
    // Compact SG of TANDEM (NSSSsimplified_fluid): 6 SGs, 28818 channels each (half primary, half secondary), 4 x 2 mm,
    // 2 m, heated perimeter 2a, plates 1 mm of steel (15.1 W/m K, 487.18 J/kg K, 9205 kg in total)
    parameter Real n_canali = 28818/2*3 "Channels of one side in a sector (3 SGs)";
    parameter SI.Area A_canali = n_canali*4e-3*2e-3 "Flow area of one side of a sector";
    parameter SI.Length D_h_canali = 4*4e-3*2e-3/(2*(4e-3 + 2e-3)) "Hydraulic diameter of a channel";
    parameter SI.Area A_scambio = n_canali*2*4e-3*2 "Heat transfer area of a side of a sector (2a x L)";
    parameter SI.Mass M_parete = 6*28818*2*((4e-3 + 0.5e-3)*(2e-3 + 0.5e-3) - 4e-3*2e-3)*8190/2 "Plates of a sector (TANDEM formula)";
    parameter SI.PressureDifference dp_gv = 222.9e3 "Primary friction of a SG sector at the sector flow (calibrated on the core flow of TANDEM at t = 0, 3715.6 kg/s)";
    // Pump of TANDEM: H = 52.93 m at zero flow, 36.25 m at 0.8504 m3/s per pump, 1500 rpm (a parabola: H0_rel = 1.46)
    parameter SI.Density d_pompa = Medium.density_pTX(150e5, 571.83, Medium.X_default) "Density at the pump (d_nom of IntegralPrimary)";
    parameter SeaCore.Reactor.Data.Core dn(
      P_nom=540e6,
      f_moderatore=0,
      UA_comb=1/8.284110e-7,
      C_comb=21393*299.7,
      p_nom=150.4e5,
      T_ingresso_nom=571.83,
      T_uscita_nom=596.72,
      m_flow_nom=3700,
      r_ingresso={0, 0, 0},
      r_uscita={0, 0, 2},
      H_attiva=2,
      A_passaggio=21964*(0.012598^2 - pi*4.7498e-3^2),
      dp_nom=22280) "E-SMR core (fuel as CrossCheckSC.CoreDiffPellet)";
    parameter SeaCore.Primary.Data.IntegralPrimary dpr(
      p_nom=150e5,
      T_calda=596.72,
      T_fredda=571.83,
      m_flow_nom=6*0.85035195*d_pompa,
      nPompe=6,
      dp_camino=1e3,
      dp_aspirazione=1e3,
      dp_downcomer=1e3,
      dp_pompa=9.80665*36.251883*d_pompa,
      w_pompa=1500*pi/30,
      J_pompa=10,
      eta_pompa=0.9,
      s_motore=0.01,
      A_camino=0.787593239,
      A_downcomer=5.749114556,
      A_aspirazione=1,
      V_plenum_inf=3.487822344,
      V_plenum_sup=18.83424066,
      V_aspirazione=0.1,
      V_mandata=2.8746,
      z_camino=7.58,
      z_gv_alto=7.58,
      z_gv_basso=5.58,
      z_pompe=5.5,
      r_plenum_inf={0, 0, 0.3},
      nNodi_gv=nGV,
      V_prz=1/6*pi*1*(3*(3.65/2)^2 + 1) + pi*3.65^2/4*1,
      A_prz=pi*3.65^2/4,
      r_prz_fondo={0, 0, 8.0},
      livello_prz=0.5,
      Q_perdite_prz=0,
      A_piastra=0.5,
      dp_piastra=2e3,
      m_flow_surge=2,
      Kv_spray=Kv_spray) "E-SMR primary (TANDEM Fluid_interface; geometry: core 0-2 m, riser 5.58 m, SG 2 m, downcomer 5.2 m)";
    parameter SeaCore.Reactor.Data.Rods dbarre(v_max=10, banda=1e-3) "Fast positioner: the rods follow the reactivity command";
    parameter Real Kv_spray = 32
      "Spray valve of IntegralPrimary (from the pump discharge): about 4.8 kg/s fully open at the pressure difference of
      the bench (pump discharge - pressurizer), like the imposed spray flow msp_max of TANDEM";
    parameter SI.Power P0 = 540e6;
    parameter SI.Energy wF = 202.509e6*1.60218e-19;
    parameter SI.Volume Vfuel = 20064*2*pi*4.05765e-3^2;
    // TANDEM controls (NSSSctrl_ex2)
    parameter SI.Temperature Tset = 585.5;
    parameter Real Kp = 17769.8851;
    parameter Real Ki = 1426.8237;
    parameter SI.Pressure pset = 150e5;
    parameter SI.Power Qback = 360e3;
    parameter SI.Power Qprop_max = 240e3;
    parameter SI.MassFlowRate msp_max = 4.8;
    // Initial profiles of the SG (TANDEM at t = 0, from the bottom of the channels)
    parameter Integer nGV = 10 "Volumes of each side of the SG (TANDEM: Nax_sg = 10)";
    parameter Real f_alpha(unit="1") = 1
      "Factor on the secondary heat transfer coefficient of TANDEM (1: same coefficient; > 1 compensates the upwind
      node temperature of the SeaCore Pipe against the mean volume temperature of ThermoPower, see NSSSCal)";
    parameter SI.SpecificEnthalpy h_sec_tandem[10] = {1067985, 1343004, 1585622, 1767654, 1958135, 2190740, 2413601,
      2612798, 2813476, 2940477};
    parameter SI.SpecificEnthalpy h_sec_start[nGV] = {Modelica.Math.Vectors.interpolate(linspace(0.1, 1, 10),
      h_sec_tandem, i/nGV) for i in 1:nGV} "Start values only";
    parameter SI.Temperature T_parete_start[nGV] = linspace(585, 565, nGV) "Start values only (from the top)";
    parameter Integer accoppiamento[nGV] = zigzag(nGV)
      "Secondary node (from the bottom) facing primary node i (from the top). TANDEM CompactSG redeclares the
      topology of its CounterCurrentFV as ThermoPower ShellAndTube(Ntp=1, inletTubeAtTop=false, inletShellAtTop=true),
      whose correspondingVolumesComputation ignores Ntp and returns the two-pass zigzag {2,3,6,7,10,9,8,5,4,1};
      counter-flow would be {nGV, ..., 1}";

    inner Modelica.Fluid.System system;
    inner SeaCore.Environment.ShipMotion nave;
    SeaCore.Primary.IntegralPrimary primario(redeclare package Medium = Medium, dp=dpr, dn=dn,
      scambioGV=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter, portata_min=0,
      nocciolo(nNodi=10, forma=fill(0.1, 10), dcin=ESMR6(), ddec=SeaCore.Reactor.Data.Decay(nGruppi=1, E={0}, lambda={1}),
        dxe=SeaCore.Reactor.Data.Xenon(gamma_I=0.0639, gamma_X=0.00237, lambda_I=2.92615e-5, lambda_X=2.10657e-5,
          sigma_X=2.71e-22, nu=2.46261, Sigma_f=63.1259758, phi_nom=P0/63.1259758/Vfuel/wF),
        dfb=SeaCore.Reactor.Data.Feedbacks(alpha_D=-2e-5, alpha_M=-60e-5, Tf_rif=979.20, Tm_rif=585.85),
        dbarre=dbarre, n_max=10, T_uscita_max=1000),
      gv(each A=A_canali, each D_h=D_h_canali, each A_scambio=A_scambio, each dp_nom=dp_gv),
      pompa(each H0_rel=52.9277496/36.251883));
    SeaCore.ThermalHydraulics.PlaneWall parete[2](each nNodi=nGV, each A=A_scambio, each s=1e-3, each lambda=15.1,
      each rho=M_parete/(A_scambio*1e-3), each c=487.18, each T_start_nodi=T_parete_start) "Plates (TANDEM capacity)";
    SeaCore.ThermalHydraulics.Pipe canali[2](redeclare each package Medium = Medium, each nNodi=nGV,
      r_a={{0, 1.2, 5.58}, {0, -1.2, 5.58}}, r_b={{0, 1.2, 7.58}, {0, -1.2, 7.58}}, each A=A_canali,
      each D_h=D_h_canali, each A_scambio=A_scambio,
      each scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.Costante, each alpha_nom=15000*f_alpha,
      each dp_nom=39.3e3, each m_flow_nom=120, each m_flow_small=1.2, each p_a_start=45.39e5, each p_b_start=45e5,
      each h_start_nodi=h_sec_start, each m_flow_start=120) "Secondary channels of a sector (upwards, counter-flow)";
    Modelica.Fluid.Sources.MassFlowSource_h alimento[2](redeclare each package Medium = Medium, each nPorts=1,
      each use_m_flow_in=true, each h=694305.44);
    Modelica.Fluid.Sources.Boundary_ph vapore[2](redeclare each package Medium = Medium, each nPorts=1, each p=45e5,
      each h=2.94e6);
    Modelica.Blocks.Sources.Ramp rampa(height=-0.2*240, duration=900, offset=240, startTime=1000) "Total feedwater";
    // Tavg control (TavgCtrl_deadZone)
    Modelica.Blocks.Nonlinear.DeadZone zonaMorta(uMax=0.5);
    Modelica.Blocks.Continuous.LimPID PI(controllerType=Modelica.Blocks.Types.SimpleController.PI, k=Kp, Ti=Kp/Ki,
      yMax=1000, yMin=-1000);
    Modelica.Blocks.Sources.Constant zero(k=0);
    // Pressure control (PressCtrl_linear); relief valve omitted (opens at 15.52 MPa)
    Modelica.Blocks.Logical.Hysteresis isteresiBackup(uLow=-(pset - 1e5), uHigh=-(pset - 1.7e5));
    Modelica.Blocks.Sources.BooleanConstant pompeAccese[6](each k=true);
    Modelica.Blocks.Sources.BooleanConstant scram(k=false);
    Real rho_barre_pcm = PI.y "Rod reactivity command";
    Real z_cmd(start=0.5) "Rod position giving the commanded reactivity";
    SI.Power Qprop;
    SI.MassFlowRate msp;
    Real n = primario.nocciolo.n;
    SI.Temperature T_ingresso = primario.nocciolo.T_ingresso;
    SI.Temperature T_uscita = primario.nocciolo.T_uscita;
    SI.Temperature Tavg = (T_ingresso + T_uscita)/2;
    SI.AbsolutePressure p_prz = primario.p_prz;
    SI.Length livello_prz = primario.pressurizzatore.livello;
    SI.MassFlowRate m_flow_nocciolo = primario.m_flow_nocciolo;
    SI.MassFlowRate m_flow_alimento = rampa.y;
    SI.SpecificEnthalpy h_vapore = (canali[1].medium[nGV].h + canali[2].medium[nGV].h)/2;
    SI.Temperature T_vapore = canali[1].medium[nGV].T;
    SI.HeatFlowRate Q_gv = sum(primario.Q_gv);
    SI.HeatFlowRate Q_riscaldatori = Qprop + Qback*(if isteresiBackup.y then 1 else 0);
    SI.MassFlowRate m_flow_spray = primario.valvolaSpray.m_flow "Actual spray flow (TANDEM: msp imposed)";
    parameter Real rhoXe0(fixed=false) "Xenon reactivity at the start (TANDEM gives it relative to the start)";
    Real rhoD_pcm = primario.nocciolo.retroazioni.rho_D*1e5;
    Real rhoM_pcm = primario.nocciolo.retroazioni.rho_M*1e5;
    Real rhoXe_pcm = (primario.nocciolo.xeno.rho_Xe - rhoXe0)*1e5;
    SI.Temperature T_mod = primario.nocciolo.T_moderatore;
    SI.Temperature T_comb = primario.nocciolo.T_combustibile;
  initial equation
    rhoXe0 = primario.nocciolo.xeno.rho_Xe;
  equation
    // Rods: reactivity command -> position on the S-shaped worth curve (z = 0.5 at zero command)
    dbarre.W_tot*(z_cmd - sin(2*pi*z_cmd)/(2*pi)) = dbarre.W_tot*0.5 + rho_barre_pcm*1e-5;
    primario.z_cmd = z_cmd;
    zonaMorta.u = Tavg - Tset;
    PI.u_m = zonaMorta.y/Tset;
    connect(zero.y, PI.u_s);
    // Heaters and sprays
    Qprop = if p_prz <= pset - 1e5 then Qprop_max elseif p_prz >= pset + 1e5 then 0
      else (p_prz - (pset + 1e5))/(-2e5)*Qprop_max;
    msp = if p_prz >= pset + 5.2e5 then msp_max elseif p_prz <= pset + 1.7e5 then 0
      else (p_prz - (pset + 1.7e5))/(3.5e5)*msp_max;
    isteresiBackup.u = -p_prz;
    primario.Q_riscaldatori = Q_riscaldatori;
    primario.apertura_spray = msp/msp_max;
    connect(pompeAccese.y, primario.pompa_accesa);
    connect(scram.y, primario.scram_manuale);
    // SG sectors: wall node i at primary node i (from the top), secondary node accoppiamento[i] (from the bottom)
    for i in 1:nGV loop
      connect(primario.heatPorts_gv1[i], parete[1].heatPorts_a[i]);
      connect(primario.heatPorts_gv2[i], parete[2].heatPorts_a[i]);
      connect(parete[1].heatPorts_b[i], canali[1].heatPorts[accoppiamento[i]]);
      connect(parete[2].heatPorts_b[i], canali[2].heatPorts[accoppiamento[i]]);
    end for;
    for k in 1:2 loop
      alimento[k].m_flow_in = rampa.y/2;
      connect(alimento[k].ports[1], canali[k].port_a);
      connect(canali[k].port_b, vapore[k].ports[1]);
    end for;
    annotation (experiment(StartTime=0, StopTime=2200, Tolerance=1e-6, Interval=1));
  end NSSS;
  model NSSSCounterflow "As NSSS, with the SG plates in true counter-flow (the geometry of the compact SG)"
    extends NSSS(accoppiamento={nGV + 1 - i for i in 1:nGV});
  end NSSSCounterflow;
  model NSSS40 "As NSSS, 40 volumes per SG side (grid check of the SG discretisation)"
    extends NSSS(nGV=40);
  end NSSS40;
  model NSSSCal "As NSSS, with the SG calibrated on the initial state of CrossCheckTD.NSSS (Tavg 584.68 K, core flow
    3710 kg/s): secondary heat transfer coefficient x 1.64, which compensates the upwind node temperature of the
    10-volume SeaCore channels against the mean volume temperature of ThermoPower (NSSS and NSSS40 give the grid
    trend), and SG primary friction 237.5 kPa; the plant then starts from the same point as TANDEM, below the dead
    zone of the Tavg controller, and the transient can be compared"
    extends NSSS(f_alpha=1.64, dp_gv=237.5e3);
  end NSSSCal;
end CrossCheckSC;
