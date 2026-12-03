within SeaCore.Secondary.Data;
record SecondaryIPWR
  "Steam cycle of one TG with the iPWR: superheated steam from the once-through SGs (estimates, docs/ASSUMPTIONS.md)"
  extends SeaCore.Secondary.Data.Secondary(
    p_vapore=5.5e6,
    surriscaldamento=25,
    m_vapore=39.6,
    m_AP=39.6,
    m_BP1=33.0,
    m_BP2=28.9,
    Kv_bypass=158);
  annotation (Documentation(info="<html>
<p>Same cycle as the reference with the steam of the once-through SGs: 39.6 kg/s per TG at 5.5 MPa with a design
superheat of 25 K (G-07, G-09; with the grid-converged quasi-static SG the ship runs at 35-38 K, an outcome of the
geometry). Design flows of the LP sections estimated by scaling those of the reference (42 → 39.6 kg/s)
and removing less water at the separator: the HP exhaust is drier (quality about 0.89 instead of 0.87). The Stodola cone
laws of the sections are tuned on these flows; valves, condenser and feedwater stay those of the reference, except the
bypass to the condenser, raised from 40 to 60 % of the flow (Kv 158): with the small inventory of the once-through SGs
the steam pressure rises faster after the turbine trip (7.17 MPa in the blackout with 40 %).</p>
</html>"));
end SecondaryIPWR;
