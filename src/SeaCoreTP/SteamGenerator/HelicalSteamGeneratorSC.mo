within SeaCoreTP.SteamGenerator;
model HelicalSteamGeneratorSC
  "Once-through SG module on ThermoPower with the SeaCore correlations in the tubes (Chen, dryout, Groeneveld, coil factors)"
  extends HelicalSteamGenerator(attritoElicoidale=true, redeclare model ScambioTubi =
    SeaCoreTP.ThermalHydraulics.HeatTransfer2phSeaCore(D_spira=d.D_spira, x_dryout=d.x_dryout));
  annotation (Documentation(info="<html>
<p>The module <code>HelicalSteamGenerator</code> with the SeaCore correlations plugged into the ThermoPower pipe: heat transfer <code>HeatTransfer2phSeaCore</code> (the function of SeaCore, through the
replaceable <code>HeatTransfer</code> of <code>Flow1DFV2ph</code>) and Colebrook friction multiplied by the Ito coil
factor at the nominal Reynolds number (<code>Kfc</code>). The two-phase friction stays the homogeneous model of
ThermoPower: Friedel and Colombo would need a copy of the pipe.</p>
</html>"));
end HelicalSteamGeneratorSC;
