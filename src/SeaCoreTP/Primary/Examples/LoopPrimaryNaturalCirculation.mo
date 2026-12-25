within SeaCoreTP.Primary.Examples;
model LoopPrimaryNaturalCirculation "SeaCoreTP two-loop primary: Natural circulation with the pumps stopped at 2 % power: steady state"
  extends BaseLoopPrimary(primario(n_start=0.02, portata_min=0, pompeRegime=false, w_pompe_start={0, 0},
    m_flow_start={27, 27}));
  Modelica.Blocks.Sources.Constant T_sec(k=dp.T_secondario);
  Modelica.Blocks.Sources.BooleanConstant pompe[2](each k=false);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_sec.y, gv1.T_sec);
  connect(T_sec.y, gv2.T_sec);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);
  // At low flow the loop flow depends on pressure differences of a few Pa: Tolerance 1e-8 is needed
  // (resolution 1e-8*15.5 MPa = 0.15 Pa); with 1e-6 the flows are noisy.
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-8, Interval=0.1));
end LoopPrimaryNaturalCirculation;
