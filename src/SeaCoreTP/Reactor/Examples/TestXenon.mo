within SeaCoreTP.Reactor.Examples;
model TestXenon "Xenon at equilibrium at nominal power, shutdown by the rods (-8000 pcm) at 10 h: xenon peak of the TANDEM kinetics (dual of SeaCore.Reactor.Examples.TestXenon)"
  extends Modelica.Icons.Example;
  parameter SeaCore.Reactor.Data.Kinetics dcin = SeaCore.Reactor.Data.U235_6groups();
  parameter SeaCore.Reactor.Data.Xenon dxe;
  parameter Modelica.Units.SI.Power P0 = 180e6 "Nominal power";
  parameter Modelica.Units.SI.Volume Vfuel = 0.6 "Fuel volume (any: the flux is set by SigmaF)";
  parameter Modelica.Units.SI.ReactionEnergy wF = 202.509e6*1.60218e-19 "Energy per fission (TANDEM)";
  parameter Modelica.Units.SI.MacroscopicCrossSection SigmaF = P0/(dxe.phi_nom*Vfuel*wF)
    "Nominal flux of TANDEM = dxe.phi_nom, as in SeaCoreTP.Reactor.Core (A-TP-NEU-08)";
  parameter Real phi_nom(unit="1/(m2.s)") = dxe.phi_nom;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.fixedState);
  TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.BaseClasses.NeutronicKinetics cinetica(
    KP=TANDEM.SMR.NSSS.NSSS_ThermoPower.Data.Core.Neutronics.KineticParameters(NPG=dcin.nGruppi,
      lambda=dcin.lambda, beta=dcin.beta*dcin.a, Beta=dcin.beta, LAMBDA=dcin.Lambda),
    P0=P0, Vfuel=Vfuel, wF=wF, nu=dxe.nu, SigmaF=SigmaF, dynamicPromptNeutrons=true,
    T0_Doppler_ext=900, T0_Coolant_ext=570, alfa_D=0, alfa_C=0, Rho0=0,
    ReactivityInsertion=TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.Utilities.ReactivityInsertion.Reactivity,
    alfa_H=0, h_0=0, A_CR=0, B_CR=0, C_CR=0, D_CR=0, XenonFeedback=true,
    gammaI=dxe.gamma_I, lambdaI=dxe.lambda_I, gammaXe=dxe.gamma_X, lambdaXe=dxe.lambda_X, sigmaXe=dxe.sigma_X,
    Nstart_I=SigmaF*phi_nom*dxe.gamma_I/dxe.lambda_I,
    Nstart_Xe=SigmaF*phi_nom*(dxe.gamma_I + dxe.gamma_X)/(dxe.lambda_X + dxe.sigma_X*phi_nom))
    "TANDEM kinetics with xenon, SeaCore data; the xenon worth is the reactivity of the kinetics";
  Modelica.Blocks.Sources.Step rho_barre(height=-8000, startTime=36000) "Shutdown by the rods [pcm]";
  Real n(unit="1") = cinetica.N/cinetica.Nstart "Relative power";
  Real rhoXe_pcm(unit="1") = cinetica.rhoXe "Xenon worth relative to the initial equilibrium [pcm]";
equation
  cinetica.CRin = rho_barre.y "Critical at the start: the xenon worth is relative to the initial equilibrium";
  cinetica.fuel.T_Doppler = 900;
  cinetica.coolant.T = 570;
  cinetica.coolant.T_in = 570;
  cinetica.coolant.T_out = 570;
  annotation (experiment(StartTime=0, StopTime=216000, Tolerance=1e-8, Interval=60));
end TestXenon;
