within SeaCore.Reactor.Data;
record ANS73_11groups "U-235 decay heat, 11 groups (RELAP4 fit similar to the ANS-5.1 proposal of 1971/1973, REF-46)"
  extends Decay(
    nGruppi=11,
    E={2.99e-3, 8.25e-3, 1.55e-2, 1.935e-2, 1.165e-2, 6.45e-3, 2.31e-3, 1.64e-3, 8.5e-4, 4.3e-4, 5.7e-4}
      "RELAP4 11-group fit of Shure's data (1961), similar to the ANS-5.1 proposal (REF-46, Table IV; REF-02)",
    lambda={1.772, 0.5774, 6.743e-2, 6.214e-3, 4.739e-4, 4.81e-5, 5.344e-6, 5.726e-7, 1.036e-7, 2.959e-8, 7.585e-10}
      "[1/s]");
  annotation (Documentation(info="<html>
<p>Sum of the fractions about 0.070. Residual power after infinite irradiation:
about 1.3% at 1 h and 0.5% at 1 day (consistent with the Way-Wigner formula).</p>
</html>"));
end ANS73_11groups;
