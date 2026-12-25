within SeaCoreTP.Reactor.Examples;
model TestDoppler "Fuel temperature ramp from 568 to 1768 K: linear Doppler of the TANDEM kinetics with the SeaCore coefficient (dual of SeaCore.Reactor.Examples.TestDoppler)"
  extends Modelica.Icons.Example;
  parameter SeaCore.Reactor.Data.Kinetics dcin = SeaCore.Reactor.Data.U235_6groups();
  parameter SeaCore.Reactor.Data.Feedbacks dfb;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.fixedState);
  TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.BaseClasses.NeutronicKinetics lineare(
    KP=TANDEM.SMR.NSSS.NSSS_ThermoPower.Data.Core.Neutronics.KineticParameters(NPG=dcin.nGruppi,
      lambda=dcin.lambda, beta=dcin.beta*dcin.a, Beta=dcin.beta, LAMBDA=dcin.Lambda),
    P0=180e6, dynamicPromptNeutrons=true, T0_Doppler_ext=dfb.Tf_rif, T0_Coolant_ext=dfb.Tm_rif,
    alfa_D=dfb.alpha_D*1e5, alfa_C=dfb.alpha_M*1e5, Rho0=0,
    ReactivityInsertion=TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.Utilities.ReactivityInsertion.Reactivity,
    alfa_H=0, h_0=0, A_CR=0, B_CR=0, C_CR=0, D_CR=0, XenonFeedback=false)
    "TANDEM kinetics with the SeaCore coefficients, as in SeaCoreTP.Reactor.Core (linear Doppler)";
  Modelica.Blocks.Sources.Ramp Tf(height=1200, duration=100, offset=568.15);
equation
  lineare.CRin = 0;
  lineare.fuel.T_Doppler = Tf.y;
  lineare.coolant.T = 568.15;
  lineare.coolant.T_in = 568.15;
  lineare.coolant.T_out = 568.15;
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-8, Interval=0.1));
end TestDoppler;
