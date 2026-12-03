within SeaCore.Propulsion.Data;
record ContainerShip
  "Turbo-electric container ship with 1 shaft and the 2 propulsion motors in tandem: KCS hull and propeller scaled up by Froude similarity"
  extends SeaCore.Propulsion.Data.NavalShip(
    nAssi=1,
    v_nom=13.1053,
    P_hotel=2.5e6,
    P_resistenza_quadro=10e6,
    m_nave=89.07e6,
    L=272.9,
    k_resistenza=14414,
    w_scia=0.2216,
    t_deduzione=0.2160,
    D=9.373,
    PD=0.9825,
    EAR=0.8,
    Z=5,
    w_nom=91.4*2*Modelica.Constants.pi/60,
    P_asse=49.1e6,
    P_motore=27e6,
    J_asse=7.2e5);
  annotation (Documentation(info="<html>
<p>Merchant variant of the ship: same reactor, turbogenerators and switchboard as the naval ship, one
shaft driven by the two propulsion motors in tandem. Values computed by <code>build/portacontainer/punto_progetto.py</code>
(docs/ASSUMPTIONS.md):</p>
<ul>
<li>Hull: KRISO Container Ship (KCS, REF-97, REF-98) scaled by the geosim factor 1.1864, chosen so that
the KCS shaft power at its design Froude number, 27.0 MW, becomes the 49.1 MW of this plant (P &prop; &lambda;^3.5):
Lpp 272.9 m, displacement 89 070 t. Resistance R = k v|v| with k = k_KCS &lambda;^2, k_KCS = T(1 - t)/V^2 from the
full-scale self-propulsion point of REF-97 (1.56 MN at 24 knots). Wake fraction and thrust deduction of the KCS
(1 - w<sub>T</sub> 0.7784, 1 - t 0.7840), independent of the scale.</li>
<li>Propeller: B-series with Z 5 and EAR 0.8 as the KP505, D = 7.9 &lambda; m; P/D 0.9825 gives the KCS thrust
coefficient (K<sub>T</sub> 0.172) at the KCS advance coefficient J 0.7144, so the equilibrium falls at the same J.
The B-series torque coefficient there (0.0298, open water, relative rotative efficiency 1) is higher than the
behind-ship value of the KP505 (0.0276): 49.1 MW are absorbed at 91.4 rpm and the design speed is 25.47 knots
instead of the 26.1 of a pure geosim.</li>
<li>Shaft line: 49.1 MW at the design speed (0.95 &times; (56.7 - 2.5 - 2.5) MWe, as in the naval power balance);
2 motors of 27 MW each; inertia scaled with D^5 from the naval shaft line (7.2e5 kg&middot;m^2, hypothesis).</li>
<li>Hotel load 2.5 MW: mean generator output measured on an 8508 TEU container ship at sea (REF-101).</li>
<li>Switchboard braking resistor of 10 MW, absorbing between 61 and 63 Hz: with the low hotel load, the rejection of the
propulsion load in a crash stop (51.7 MW to about 4 MW left on the TGs) brought the frequency to 70 Hz, above the
overspeed trip of the TGs (110 %); the resistor keeps on the TGs a load similar to the naval ship's (hypothesis).</li>
</ul>
<p>Reverse-rotation factors, added mass, torque limit and motor efficiency are those of the naval ship
(assumptions A-PRO-02, A-PRO-05, A-PRO-06).</p>
</html>"));
end ContainerShip;
