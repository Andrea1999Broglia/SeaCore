package CrossCheckTD "Benches of the code-to-code verification against TANDEM v1.1: TANDEM side"
  extends Modelica.Icons.Package;

  model KinESMR "TANDEM point kinetics with the E-SMR data (6 groups), no feedback unless modified"
    extends TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.BaseClasses.NeutronicKinetics(
      KP=TANDEM.SMR.NSSS.NSSS_ThermoPower.Data.Core.Neutronics.SixGroups_ESMR,
      P0=540e6,
      T0_Doppler_ext=999.09,
      T0_Coolant_ext=585.85,
      alfa_D=0,
      alfa_C=0,
      Rho0=0,
      alfa_H=0,
      h_0=0,
      A_CR=0,
      B_CR=0,
      C_CR=0,
      D_CR=0,
      SigmaF=63.1259758,
      XenonFeedback=false);
  end KinESMR;

  model Kinetics "E-SMR point kinetics, 6 and 8 groups, reactivity steps of +0.1 $ and -0.5 $ at t = 1 s"
    inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.fixedState);
    KinESMR k6p;
    KinESMR k6n;
    KinESMR k8p(KP=TANDEM.SMR.NSSS.NSSS_ThermoPower.Data.Core.Neutronics.EightGroups_ESMR);
    KinESMR k8n(KP=TANDEM.SMR.NSSS.NSSS_ThermoPower.Data.Core.Neutronics.EightGroups_ESMR);
    Modelica.Blocks.Sources.Step r6p(height=0.1*605.33, startTime=1) "pcm";
    Modelica.Blocks.Sources.Step r6n(height=-0.5*605.33, startTime=1) "pcm";
    Modelica.Blocks.Sources.Step r8p(height=0.1*717.962, startTime=1) "pcm";
    Modelica.Blocks.Sources.Step r8n(height=-0.5*717.962, startTime=1) "pcm";
    Real n6p = k6p.P/k6p.P0;
    Real n6n = k6n.P/k6n.P0;
    Real n8p = k8p.P/k8p.P0;
    Real n8n = k8n.P/k8n.P0;
  equation
    connect(r6p.y, k6p.CRin);
    connect(r6n.y, k6n.CRin);
    connect(r8p.y, k8p.CRin);
    connect(r8n.y, k8n.CRin);
    k6p.fuel.T_Doppler = 999.09;
    k6n.fuel.T_Doppler = 999.09;
    k8p.fuel.T_Doppler = 999.09;
    k8n.fuel.T_Doppler = 999.09;
    k6p.coolant.T = 585.85;
    k6n.coolant.T = 585.85;
    k8p.coolant.T = 585.85;
    k8n.coolant.T = 585.85;
    k6p.coolant.T_in = 573.15;
    k6n.coolant.T_in = 573.15;
    k8p.coolant.T_in = 573.15;
    k8n.coolant.T_in = 573.15;
    k6p.coolant.T_out = 597.94;
    k6n.coolant.T_out = 597.94;
    k8p.coolant.T_out = 597.94;
    k8n.coolant.T_out = 597.94;
    annotation (experiment(StartTime=0, StopTime=60, Tolerance=1e-8, Interval=0.01));
  end Kinetics;

  model Xenon "E-SMR kinetics with xenon and an algebraic Doppler feedback (400 K of effective fuel temperature per
    unit power, -2 pcm/K): rod step of -100 pcm at 1 h, 72 h"
    inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.fixedState);
    KinESMR k(XenonFeedback=true, alfa_D=-2);
    Modelica.Blocks.Sources.Step rod(height=-100, startTime=3600) "pcm";
    Real n = k.P/k.P0;
    Real rhoXe_pcm = k.rhoXe;
    Real rhoD_pcm = k.Doppler_Reactivity;
  equation
    connect(rod.y, k.CRin);
    k.fuel.T_Doppler = 999.09 + 400*(n - 1);
    k.coolant.T = 585.85;
    k.coolant.T_in = 573.15;
    k.coolant.T_out = 597.94;
    annotation (experiment(StartTime=0, StopTime=259200, Tolerance=1e-8, Interval=60));
  end Xenon;
  model Core "E-SMR core (TANDEM Core: 10 axial x 5 radial fuel nodes, 6 groups, Doppler -2 pcm/K on the Rowlands
    temperature, coolant -60 pcm/K, no xenon) with imposed flow (3700 kg/s) and inlet temperature (300 C), outlet at
    15 MPa: inlet temperature step of -5 K at 10 s, rod step of -50 pcm at 300 s"
    import Modelica.Constants.pi;
    inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
    TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.Core core(
      KP=TANDEM.SMR.NSSS.NSSS_ThermoPower.Data.Core.Neutronics.SixGroups_ESMR,
      Nf=20064,
      Np=0,
      core_dp=ThermoPower.Choices.Flow1D.FFtypes.Cfnom,
      dpnom=22280,
      Cfnom=0.0037,
      XenonFeedback=false,
      Nstart=core.Pnom*core.KP.LAMBDA*core.nu/core.wF/(core.Nf*core.Ha*pi*core.Rf^2),
      neutronicKinetics(initOpt=ThermoPower.Choices.Init.Options.fixedState));
    ThermoPower.Water.SourceMassFlow ingresso(w0=3700, p0=150e5 + 22280, use_T=true, T=573.15, use_in_T=true);
    ThermoPower.Water.SinkPressure uscita(p0=150e5);
    Modelica.Blocks.Sources.Step T_ingresso(height=-5, offset=573.15, startTime=10);
    Modelica.Blocks.Sources.Step barre(height=-50, startTime=300) "pcm";
    Modelica.Blocks.Sources.Constant sorgente(k=0) "No external neutron source";
    Real n = core.Power/core.Pnom;
    Modelica.Units.SI.Temperature T_uscita = core.moderatorFlow1D.T[core.Nax + 1];
    Modelica.Units.SI.Temperature T_comb = core.neutronicKinetics.fuel.T_Doppler "Effective (Rowlands) fuel temperature";
    Modelica.Units.SI.Temperature T_mod = core.neutronicKinetics.coolant.T "Mean coolant temperature for the feedback";
    Real rho_pcm = core.Reactivity;
    Real rhoD_pcm = core.neutronicKinetics.Doppler_Reactivity;
    Real rhoM_pcm = core.neutronicKinetics.Coolant_Density_Reactivity;
  equation
    connect(T_ingresso.y, ingresso.in_T);
    connect(ingresso.flange, core.flangeA);
    connect(core.flangeB, uscita.flange);
    connect(barre.y, core.rhoCR);
    connect(sorgente.y, core.S);
    annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-6, Interval=0.1));
  end Core;
  model NSSS "E-SMR NSSS of TANDEM (Test_NSSSsimple_fluid: controls NSSSctrl_ex2, feedwater 240 kg/s at 694.3 kJ/kg and
    4.5 MPa) with the feedwater ramp of the test (-20 % in 900 s) delayed from 100 s to 1000 s, so that the plant
    settles first (at t = 0 the Tavg controller is outside its dead zone and the proportional heaters are on).
    Changes needed by omc, as modifiers: no initial pressure in the SG primary (redundant with the pressurizer one) and
    point kinetics with initOpt = fixedState (steadyState is singular: amplitude undetermined); -noHomotopyOnFirstTry"
    extends TANDEM.SMR.NSSS.NSSS_ThermoPower.Test.Test_NSSSsimple_fluid(
      nSSS_fluid(SG(Primary(noInitialPressure=true)),
        core(neutronicKinetics(initOpt=ThermoPower.Choices.Init.Options.fixedState))),
      ramp(startTime=1000));
    Real n = nSSS_fluid.core.Power/540e6 "Relative reactor power";
    Modelica.Units.SI.Temperature Tavg = nSSS_fluid.Tavg.y;
    Modelica.Units.SI.Temperature T_ingresso = nSSS_fluid.sensT1_2.T;
    Modelica.Units.SI.Temperature T_uscita = nSSS_fluid.sensT1_1.T;
    Modelica.Units.SI.AbsolutePressure p_prz = nSSS_fluid.pressurizer.pressurizer.p;
    Modelica.Units.SI.Length livello_prz = nSSS_fluid.pressurizer.pressurizer.y;
    Modelica.Units.SI.MassFlowRate m_flow_nocciolo = nSSS_fluid.Riser.w;
    Modelica.Units.SI.MassFlowRate m_flow_alimento = sourceMassFlow.w;
    Modelica.Units.SI.SpecificEnthalpy h_vapore = nSSS_fluid.SG.Secondary.h[end];
    Modelica.Units.SI.Temperature T_vapore = nSSS_fluid.SG.Secondary.T[end];
    Modelica.Units.SI.HeatFlowRate Q_gv = nSSS_fluid.SG.Secondary.Q;
    Real rho_barre_pcm = nSSS_fluid.core.neutronicKinetics.CR_Reactivity;
    Modelica.Units.SI.HeatFlowRate Q_riscaldatori = nSSS_fluid.pressurizer.pressurizer.Qh;
    Modelica.Units.SI.MassFlowRate m_flow_spray = nSSS_fluid.pressurizer.pressurizer.msp;
    Real rhoD_pcm = nSSS_fluid.core.neutronicKinetics.Doppler_Reactivity;
    Real rhoM_pcm = nSSS_fluid.core.neutronicKinetics.Coolant_Density_Reactivity;
    Real rhoXe_pcm = nSSS_fluid.core.neutronicKinetics.rhoXe;
    Modelica.Units.SI.Temperature T_mod = nSSS_fluid.core.neutronicKinetics.coolant.T;
    Modelica.Units.SI.Temperature T_comb = nSSS_fluid.core.neutronicKinetics.fuel.T_Doppler;
    annotation (experiment(StartTime=0, StopTime=2200, Tolerance=1e-6, Interval=1));
  end NSSS;
  model NSSS40 "As NSSS, 40 volumes per SG side (Nax_sg = 40; same zigzag topology of ThermoPower ShellAndTube)"
    extends NSSS(nSSS_fluid(Nax_sg=40));
  end NSSS40;
end CrossCheckTD;
