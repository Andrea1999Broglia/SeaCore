within SeaCoreTP.Primary.Examples;
model LoopPrimaryNaturalCirculationSeaCore
  "Reference: the SeaCore bench LoopPrimaryNaturalCirculation (natural circulation) with 10 axial nodes in the core, as the TANDEM core of SeaCoreTP"
  extends SeaCore.Primary.Examples.LoopPrimaryNaturalCirculation(primario(nocciolo(nNodi=10)));
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-8, Interval=0.1), Documentation(info="<html>
<p>Same axial resolution of the core in the two libraries. With the default single upwind node of SeaCore the whole core is at the outlet
temperature, the thermal centre of the source is too low and the natural-circulation flow is 5 % higher (TP-27).</p>
</html>"));
end LoopPrimaryNaturalCirculationSeaCore;
