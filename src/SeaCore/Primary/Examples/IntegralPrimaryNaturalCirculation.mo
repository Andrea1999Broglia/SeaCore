within SeaCore.Primary.Examples;
model IntegralPrimaryNaturalCirculation
  "Integral primary (iPWR): natural circulation with the pumps stopped at 2 % power, steady state"
  extends BaseIntegralPrimary(primario(n_start=0.02, portata_min=0, pompeRegime=false,
    w_pompe_start=zeros(dp.nPompe), m_flow_start=80,
    pompa(each nu(start=80/(dp.nPompe*dp.m_flow_pompa)))));
  // Start value of the relative pump flow: Dymola iterates on nu at initialization and without it starts from zero
  // flow, where the head curve of a stopped pump is flat (Newton fails, enthalpies leave the IF97 range)
  Modelica.Blocks.Sources.Constant T_sec(k=dp.T_secondario);
  Modelica.Blocks.Sources.BooleanConstant pompe[dp.nPompe](each k=false);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_sec.y, gv1.T_sec);
  connect(T_sec.y, gv2.T_sec);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);
  // Flows at low head: Tolerance 1e-8 as in the reference (docs/ASSUMPTIONS.md)
  annotation (experiment(StartTime=0, StopTime=200, Tolerance=1e-8, Interval=0.1));
end IntegralPrimaryNaturalCirculation;
