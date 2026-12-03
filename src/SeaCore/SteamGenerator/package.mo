within SeaCore;
package SteamGenerator "Steam generators: recirculating U-tube SG (Åström-Bell) of the reference and helical once-through modules of the iPWR"
  extends Modelica.Icons.Package;

  annotation (Documentation(info="<html>
<p>U-tube SG (reference): the primary side (U-tubes) is in the loops of <code>Primario</code>; this package contains the
tube wall, the boiling on the outer side (Thom correlation) and the lumped secondary side of
Åström and Bell (riser, dome with separators, downcomer), with level and shrink &amp; swell.</p>
<p>Once-through helical modules (iPWR): finite-volume (<code>HelicalSteamGenerator</code>) and quasi-static
(<code>HelicalSteamGeneratorQS</code>) secondary side, with the PRHRS for decay-heat removal.</p>
</html>"));
end SteamGenerator;
