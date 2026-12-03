# SeaCore — Component reference

This document describes, component by component, what each class of the `SeaCore` library does, its
connectors (inputs and outputs), its main parameters and the equations that govern it. It is written from the
source code in `src/SeaCore/` (library classes only; test models in the `Examples` sub-packages are listed at
the end of each package). Where the code and this document disagree, the code is right: please report it.

Companion documents: `docs/USER_GUIDE.md` (installation, running, building models), `docs/ASSUMPTIONS.md`
(assumption IDs `A-*` and the index of all `Data` parameters), `docs/REFERENCES.md` (reference IDs `REF-*`).

## Contents

0. [Conventions](#0-conventions)
1. [Environment](#1-environment) — ship motion and effective gravity
2. [Reactor](#2-reactor) — point kinetics, decay heat, poisons, fuel, rods, protections, core
3. [ThermalHydraulics](#3-thermalhydraulics) — pipe, volume, pump, heat exchanger, correlations
4. [Primary](#4-primary) — pressurizers, loops, integral (iPWR) and 2-loop primary circuits
5. [SteamGenerator](#5-steamgenerator) — helical once-through module, U-tube SG, PRHRS
6. [Secondary](#6-secondary) — turbine, tanks, condenser, feedwater
7. [Electrical](#7-electrical) — quasi-static grid, generators, motors, battery, diesel
8. [Propulsion](#8-propulsion) — propulsion motor, B-series propeller, hull
9. [Controls](#9-controls) — regulators and protections
10. [Plant](#10-plant) — the complete ships (iPWR and 2-loop)

---

## 0. Conventions

**Names.** Class names are in English; variables, parameters, instances and enumeration literals are in Italian,
because they are the column names of the result files (see the glossary in `docs/USER_GUIDE.md`). The most common
words: *portata* flow, *pressione* pressure, *potenza* power, *ingresso/uscita* inlet/outlet, *nodi* nodes,
*dati* data record, *rif* reference, *nom* nominal, *start* initial value, *misurato* measured, *comando/cmd* command,
*regime* steady state, *barre* rods, *nocciolo* core, *combustibile* fuel, *refrigerante* coolant, *vapore* steam,
*alimento* feedwater, *nave* ship, *elica* propeller, *scafo* hull, *rete* grid.

**Units.** SI everywhere (`Modelica.Units.SI`); relative quantities have `unit="1"`. Reactivity is $\Delta k/k$
($1\ \text{pcm}=10^{-5}$). Temperatures in K.

**Connectors.** Only MSL connectors are used:
- fluid: `Modelica.Fluid.Interfaces.FluidPort_a/_b` (pressure $p$, mass flow $\dot m$ positive *into* the component,
  stream variable $h_\text{outflow}$); the medium is always `Modelica.Media.Water.StandardWater` (IF97) unless
  redeclared;
- heat: `Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a/_b` ($T$, $\dot Q$ positive into the component);
- rotational mechanics: `Modelica.Mechanics.Rotational.Interfaces.Flange_a/_b` ($\varphi$, $\tau$);
- electrical: `Modelica.Electrical.Analog.Interfaces.PositivePin/NegativePin` ($v$, $i$) of an *equivalent*
  switchboard that carries active power only (voltage proportional to frequency; see §7);
- signals: `Modelica.Blocks.Interfaces.RealInput/RealOutput/BooleanInput/BooleanOutput`.

**Ship frame.** $x$ towards the bow, $y$ to port, $z$ upwards; origin at the centre of rotation. Port positions
`r_a`, `r_b` are in metres in this frame. Every model that contains a `ThermalHydraulics.Pipe` needs
`inner SeaCore.Environment.ShipMotion nave` at the top level.

**Notation in the equations.** $\dot m$ mass flow, $h$ specific enthalpy, $\rho$ density (or reactivity in §2,
from context), $u$ specific internal energy, $V$ volume, $A$ area, $D$ diameter, $L$ length, $\omega$ angular
speed, $\tau$ torque or time constant (from context), $n$ relative fission power, subscript *nom* nominal value.
Medium properties are IF97 functions written $h(p,T)$, $T(p,h)$, $\rho(p,h)$, etc.

**Operators in the equations.**
- $\mathrm{sat}_{[a,b]}(x)=\max\bigl(a,\min(b,x)\bigr)$: saturation (clamp) of $x$ to the interval $[a,b]$; in the
  code it is written `max(a, min(b, x))`. Example: in `ControlRods` (§2.8) $\mathrm{sat}_{[0,1]}$ keeps the command
  within the rod stroke and $\mathrm{sat}_{[-1,1]}$ of the error divided by a band gives a proportional positioner
  that moves at the maximum speed outside the band.
- $\mathrm{pre}(v)$: the Modelica operator `pre()`, the value of the discrete variable $v$ (Boolean, Integer, or
  Real assigned in a `when`) immediately before the current event (left limit); between events
  $\mathrm{pre}(v)=v$. It is used for three purposes: a **latch**, `scram = pre(scram) or trip`, which stays true
  once set (§2.9; its initial value is set with `pre(scram) = false` in the `initial equation`); a
  **hysteresis**, where the release threshold applies only if the signal was already on (`pre(blocco)` in `RodWithdrawalBlock`, §9.2); and to
  **break an algebraic loop** between Boolean signals, which are then resolved at successive event iterations
  (`pre(inibito)` in `ProtectionsIPWR`, §9.9). Writing `v = v or trip` instead would not determine $v$.
- $\mathrm{regStep}(x,y_1,y_2,\epsilon)$, $\mathrm{regSquare}(x,\epsilon)$: the smooth, event-free functions of
  `Modelica.Fluid.Utilities`; regStep is $y_1$ for $x>\epsilon$, $y_2$ for $x<-\epsilon$ and a smooth blend
  in between; regSquare is $x|x|$ regularised around zero, with finite slope at $x=0$.

---

## 1. Environment

Package `SeaCore.Environment`: motion of the ship and the effective acceleration field that the fluid feels. It
exists because in `Modelica.Fluid` gravity and heights are parameters, so MSL pipes cannot see roll, pitch and
heave.

### 1.1 `ShipMotion` (use as `inner ... nave`)

**What it is.** `ShipMotion` is not a seakeeping model: it does not compute how the hull moves in waves. It
*prescribes* the rigid-body motion of the hull with respect to the earth and turns it into the acceleration field
that the fluid feels inside the ship. The coupling is one way: the motion acts on the plant, the plant does not act
on the motion. One instance `inner SeaCore.Environment.ShipMotion nave` sits at the top level of the model; every
component that needs it (`Pipe`, `Volume`, `Pressurizer`, `LinearPressurizer`, `HelicalSteamGeneratorQS`, the
Åström–Bell `SecondarySide`) declares `outer Environment.ShipMotion nave` and reads the same three vectors `g0`,
`w`, `dw`.

**Why the fluid needs it.** All component positions (`r_a`, `r_b`, `r`, `r_fondo`, …) are fixed in the ship frame,
which moves with the hull. A frame that rotates and accelerates is not inertial: for the fluid at rest relative to
the hull, the hydrostatic balance is not $\nabla p=\rho\,\mathbf g$ but
$$\nabla p=\rho\,\mathbf g_\text{eff}(\mathbf r),\qquad \mathbf g_\text{eff}(\mathbf r)=\mathbf g-\mathbf a_P(\mathbf r),$$
where $\mathbf a_P$ is the absolute acceleration of the point $P$ of the hull at position $\mathbf r$. In words:
$\mathbf g_\text{eff}$ is the direction and strength a plumb line would show at that point of the ship. The pressure
difference between two points of a fluid column is $\Delta p=\int\rho\,\mathbf g_\text{eff}\cdot d\mathbf r$, and
this is how the ship motion enters the momentum balance of the pipes and the hydrostatic heads of volumes and
pressurizer (§1.3).

**The inputs, conceptually.** A rigid hull has six degrees of freedom: three translations (surge along $x$, sway
along $y$, heave along $z$) and three rotations (roll about $x$, pitch about $y$, yaw about $z$). `ShipMotion` keeps
the three that change the acceleration field appreciably for an on-board fluid system and drops the others
(A-PRO-08):

| Motion | Kept as | Why this quantity |
|---|---|---|
| roll $\varphi$ (about $x$, the keel) | angle, with rate and acceleration | the angle tilts gravity athwartships; rate and acceleration give centrifugal and tangential accelerations away from the roll axis |
| pitch $\theta$ (about $y$) | angle, with rate and acceleration | same, along the keel |
| heave (vertical translation of the origin) | **acceleration** $a_z$ only | a translation changes the field only through its acceleration (uniform motion is invisible to the fluid), so displacement and velocity are not needed |
| static heel $\varphi_0$, trim $\theta_0$ | constant angles | list of a damaged or unevenly loaded ship, trim of a loaded ship; added to the oscillations |
| surge, sway, yaw | not modelled | horizontal wave accelerations are small compared with the roll and pitch effects; yaw rates are slow |

The origin of the frame is the **centre of rotation** (roll and pitch axes cross there; for a real ship close to the
centre of gravity), and every position is measured from it. This matters: the tangential and centrifugal terms grow
with the distance from the axes, so the same roll moves a component far above the origin more than one on it. In
the library primaries the vessel axis is the $z$ axis of the frame, the core is at $z=-4\ldots-2.8$ m and the
pressurizer bottom at $z=9.3$ m (`Reactor.Data.Core`, `Primary.Data.IntegralPrimary`).

The motions come from one of two sources, chosen with `use_input`:
- `use_input=false` (default): **parametric sinusoids**, one per motion, i.e. a regular sea with a single period
  per motion. Amplitudes default to zero, so a model with a plain `nave` sees a still sea (only $g$). This is what
  all library scenarios use (table below).
- `use_input=true`: **external signals** `rollio_in`, `beccheggio_in` [rad] and `sussulto_in` [m/s²], e.g. a time
  series from a seakeeping code or from measurements (through a `CombiTimeTable`), or any `Modelica.Blocks` source.
  The angles are added to `rollio0`, `beccheggio0`.

| Kind | Name | Description |
|---|---|---|
| parameter | `g` | gravitational acceleration (default $g_n$) |
| parameter | `use_input` | `false`: parametric sinusoids; `true`: external signals |
| parameter | `rollio0`, `beccheggio0` | static heel and trim [rad] |
| parameter | `rollio_amp/_T/_fase`, `beccheggio_amp/_T/_fase`, `sussulto_amp/_T/_fase` | amplitude, period, phase of roll, pitch, heave (heave amplitude is an **acceleration**, m/s²) |
| parameter | `f_filtro` | natural frequency of the 2nd-order filter on external signals (default 2 Hz) |
| input (conditional) | `rollio_in`, `beccheggio_in` [rad], `sussulto_in` [m/s²] | external motions, only if `use_input` |
| output (variables) | `phi, dphi, ddphi`, `theta, dtheta, ddtheta`, `a_z` | angles, rates, accelerations |
| output (variables) | `g0[3]`, `w[3]`, `dw[3]` | read by the components through `outer` |

Motions used in the library:

| Model | Roll | Pitch | Heave acceleration | Equivalent heave displacement |
|---|---|---|---|---|
| `Plant.Examples.HeavySea`, `HeavySeaIPWR` (naval ship) | ±15°, 10 s | ±5°, 7 s | ±1 m/s², 8 s | ±1.62 m |
| `Plant.Examples.ContainerShip.HeavySea[IPWR]` | ±10°, 25 s | ±2°, 10 s | ±0.5 m/s², 10 s | ±1.27 m |
| `Environment.Examples.TestShipMotion`, `Reactor.Examples.CoreRolling`, `ThermalHydraulics.Examples.TestColumnRolling` | ±20°, 10 s | ±5°, 7 s | ±1 m/s², 8 s | ±1.62 m |
| `Primary.Examples.IntegralPrimaryRolling`, `LoopPrimaryRolling` | ±20°, 10 s | — | — | |
| `ThermalHydraulics.Examples.TestVolume` | ±15°, 10 s | — | — | |
| `ThermalHydraulics.Examples.TestColumnHeel` | static heel 20° | — | — | |

(The heave displacement is $A_z/\Omega_z^2$, shown only to read the acceleration amplitude.)

**Equations.** `ShipMotion` computes, in this order, the motion histories, the attitude of the hull, and the three
vectors $\mathbf g_0$, $\boldsymbol\omega$, $\dot{\boldsymbol\omega}$; `gEff` (§1.2) then combines them for a
given point.

*1. Motion histories.* With sinusoids ($\Omega=2\pi/T$, phase $\psi$) the angles and their exact derivatives are
$$\varphi=\varphi_0+A_\varphi\sin(\Omega_\varphi t+\psi_\varphi),\quad
\dot\varphi=A_\varphi\Omega_\varphi\cos(\cdot),\quad \ddot\varphi=-A_\varphi\Omega_\varphi^2\sin(\cdot)$$
and the same for $\theta$; $a_z=A_z\sin(\Omega_z t+\psi_z)$, positive upwards (earth vertical).

With external signals only the angles are given, but the field needs their first and second derivatives, and a
raw signal (a table, a step) has none or infinite ones. A critically damped 2nd-order filter ($\zeta=1$,
$\omega_f=2\pi f_\text{filtro}$) produces a smooth angle together with its derivatives as states:
$$\ddot\varphi=\omega_f^2(\varphi_0+\varphi_\text{in}-\varphi)-2\zeta\omega_f\dot\varphi
\qquad\Longleftrightarrow\qquad \frac{\varphi}{\varphi_0+\varphi_\text{in}}=\frac{\omega_f^2}{(s+\omega_f)^2}$$
(same for $\theta$), initialised at rest on the input ($\varphi(0)=\varphi_0+\varphi_\text{in}(0)$,
$\dot\varphi(0)=0$). With the default 2 Hz the filter delays the motion by about $2/\omega_f=0.16$ s and
attenuates it by less than 0.5 % for periods of 7 s and longer (phase lag 8° at 7 s, 6° at 10 s, 2° at 25 s): it
smooths, it does not change the motion. The heave acceleration needs no derivative and passes unfiltered,
$a_z=a_{z,\text{in}}$.

*2. Attitude.* The rotation from the ship frame to the earth frame (earth $Z$ upwards) is
$$R=R_y(\theta)\,R_x(\varphi),\qquad
R_x(\varphi)=\begin{pmatrix}1&0&0\\0&\cos\varphi&-\sin\varphi\\0&\sin\varphi&\cos\varphi\end{pmatrix},\quad
R_y(\theta)=\begin{pmatrix}\cos\theta&0&\sin\theta\\0&1&0\\-\sin\theta&0&\cos\theta\end{pmatrix}$$
i.e. the hull rolls about its own keel and then pitches about the horizontal transverse axis; yaw is neglected (it
does not change the vertical). Sign conventions (right-hand rule): roll positive about $+x$, so $\varphi>0$ lifts
the port side and lowers starboard; pitch positive about $+y$, so $\theta>0$ puts the bow down.

*3. Uniform part: gravity and heave, $\mathbf g_0$.* At the origin the absolute acceleration is only the heave,
$a_z$ along the earth vertical, so in the earth frame $\mathbf g-\mathbf a_O=(0,0,-g-a_z)$. The components need it in
the ship frame, $\mathbf g_0=R^T(0,0,-(g+a_z))^T$:
$$\mathbf g_0=(g+a_z)\,\begin{pmatrix}\sin\theta\\-\cos\theta\sin\varphi\\-\cos\theta\cos\varphi\end{pmatrix}
\qquad\begin{array}{l}\leftarrow\text{along the keel: towards the bow when it is down}\\
\leftarrow\text{athwartships: towards the low side}\\
\leftarrow\text{along the ship's vertical: reduced by the tilt}\end{array}$$
Two effects in one vector. The **attitude** turns gravity in the ship frame: with 15° of heel a vertical pipe of
the plant sees $g\cos15°=0.966\,g$ along its axis, and a horizontal pipe athwartships sees $g\sin15°=2.54$ m/s²
along its axis, so it acquires a hydrostatic head it does not have upright. The **heave** scales the magnitude like
an elevator: accelerating upwards ($a_z>0$) the fluid is heavier, downwards lighter. Its magnitude is
$|\mathbf g_0|=g+a_z$; its direction is that of a plumb line at the origin.

*4. Rotation: $\boldsymbol\omega$ and $\dot{\boldsymbol\omega}$.* The angular velocity of the hull, written in the
ship frame, is the sum of the roll rate about the ship's $x$ axis and the pitch rate about the earth's horizontal
transverse axis; in a heeled hull that axis is not the ship's $y$ but $(0,\cos\varphi,-\sin\varphi)$:
$$\boldsymbol\omega=\dot\varphi\begin{pmatrix}1\\0\\0\end{pmatrix}+\dot\theta\begin{pmatrix}0\\\cos\varphi\\-\sin\varphi\end{pmatrix}
=\begin{pmatrix}\dot\varphi\\\dot\theta\cos\varphi\\-\dot\theta\sin\varphi\end{pmatrix}$$
and its time derivative (the same in the earth and ship frames, because $\boldsymbol\omega\times\boldsymbol\omega=0$):
$$\dot{\boldsymbol\omega}=\begin{pmatrix}\ddot\varphi\\\ddot\theta\cos\varphi-\dot\theta\dot\varphi\sin\varphi\\
-\ddot\theta\sin\varphi-\dot\theta\dot\varphi\cos\varphi\end{pmatrix}$$
For small angles $\boldsymbol\omega\approx(\dot\varphi,\dot\theta,0)$ and
$\dot{\boldsymbol\omega}\approx(\ddot\varphi,\ddot\theta,0)$; the terms with $\sin\varphi$ and the products
$\dot\theta\dot\varphi$ are the (second-order) coupling of simultaneous roll and pitch. These two vectors do not
act at the origin: `gEff` multiplies them by the position (§1.2).

**Example: pure roll.** With $\theta=0$, $\boldsymbol\omega=(\dot\varphi,0,0)$ and a point $\mathbf r=(x,y,z)$,
§1.2 gives
$$\mathbf g_\text{eff}=\begin{pmatrix}0\\
-(g+a_z)\sin\varphi\;+\;\ddot\varphi\,z\;+\;\dot\varphi^2y\\
-(g+a_z)\cos\varphi\;-\;\ddot\varphi\,y\;+\;\dot\varphi^2z\end{pmatrix}$$
where the three terms of each row are, in order, tilt and heave ($\mathbf g_0$), tangential and centrifugal.
In a sinusoidal roll $\ddot\varphi=-\Omega^2(\varphi-\varphi_0)$: at the end of a swing the tangential term has the
same sign as the tilt term above the roll axis ($z>0$) and the opposite sign below it, so components high in the
ship feel a larger athwartships load, $\approx-\varphi(g+\Omega^2z)$ for small angles. The centrifugal term points
away from the axis and peaks when the hull passes upright (maximum $\dot\varphi$), at twice the roll frequency.
Orders of magnitude at the pressurizer bottom ($z=9.3$ m):

| | naval ship, ±15°/10 s | container ship, ±10°/25 s |
|---|---|---|
| athwartships, tilt $g\sin\varphi_\text{max}$ | 2.54 m/s² | 1.70 m/s² |
| athwartships, tangential $\ddot\varphi_\text{max}z$ | 0.96 m/s² | 0.10 m/s² |
| vertical, tilt loss $g(1-\cos\varphi_\text{max})$ | 0.33 m/s² | 0.15 m/s² |
| vertical, centrifugal $\dot\varphi_\text{max}^2z$ | 0.25 m/s² | 0.02 m/s² |
| vertical, heave $A_z$ | 1 m/s² | 0.5 m/s² |

The slow roll of the large container ship leaves practically only the quasi-static tilt; the faster roll of the
naval ship adds dynamic terms of 10–40 % of it.

### 1.2 `gEff` (function)

Effective gravitational acceleration at a point $\mathbf r$ of the ship frame (inputs `g0`, `w`, `dw`, `r`; output
`g[3]`):
$$\mathbf g_\text{eff}(\mathbf r)=\underbrace{\mathbf g_0}_{\text{gravity, heave}}
-\underbrace{\dot{\boldsymbol\omega}\times\mathbf r}_{\text{tangential (Euler)}}
-\underbrace{\boldsymbol\omega\times(\boldsymbol\omega\times\mathbf r)}_{\text{centripetal}}$$
It is $\mathbf g-\mathbf a_P$ with the rigid-body acceleration of the hull point $P$,
$\mathbf a_P=\mathbf a_O+\dot{\boldsymbol\omega}\times\mathbf r+\boldsymbol\omega\times(\boldsymbol\omega\times\mathbf r)$
(written in the ship frame, $\mathbf r$ constant in it): the origin's acceleration and gravity are in $\mathbf g_0$
(§1.1, step 3), the other two terms are the acceleration that the rotation adds at distance $\mathbf r$. The
tangential term is due to the angular acceleration and is perpendicular to both $\dot{\boldsymbol\omega}$ and
$\mathbf r$; the centrifugal term $-\boldsymbol\omega\times(\boldsymbol\omega\times\mathbf r)=\omega^2\mathbf r_\perp$
points away from the rotation axis ($\mathbf r_\perp$ is the component of $\mathbf r$ perpendicular to
$\boldsymbol\omega$).

The fluid moves relative to the hull, so the full relative acceleration has also the Coriolis term
$-2\boldsymbol\omega\times\mathbf v$. For 1-D flow $\mathbf v$ lies along the pipe axis and
$(\boldsymbol\omega\times\mathbf v)\cdot\mathbf v=0$: the Coriolis force is perpendicular to the axis and has no
component in the axial momentum balance, which is the only one the components solve, so it is left out.

$\mathbf g_\text{eff}$ is affine in $\mathbf r$, which `Pipe` exploits to integrate it exactly along a straight
segment (§3.1).

### 1.3 How the components use it

Every component turns the field into a pressure difference between two points of the ship frame,
$\Delta p=\rho\,\mathbf g_\text{eff}(\mathbf r_m)\cdot(\mathbf r_2-\mathbf r_1)$ with $\mathbf r_m$ the midpoint:
exact for uniform density, since the line integral of an affine field equals its midpoint value times the chord.
Upright and at rest $\mathbf g_\text{eff}=(0,0,-g)$ and this is the familiar $-\rho g\Delta z$.

| Component | Where | Two points |
|---|---|---|
| `ThermalHydraulics.Pipe` | gravity term $\Delta p_{g,j}$ of the momentum balance of each segment (§3.1) | ends of the segment |
| `ThermalHydraulics.Volume` | head between the centre (state pressure) and each port (§3.2) | centre, port |
| `Primary.Components.Pressurizer`, `LinearPressurizer` | head of the liquid between the steam space and the surge port | bottom and free surface, field at mid-level |
| `SteamGenerator.HelicalSteamGeneratorQS` | gravity term of the quasi-static secondary column | ends of each node along the bundle axis |
| `SteamGenerator.Components.SecondarySide` | gravity of the recirculation in the Åström–Bell model: component of $\mathbf g_\text{eff}$ along the ship's $z$ axis | centre of the tube bundle `r` |

In a closed loop the sum of these terms is the natural-circulation driving head,
$-\oint\rho\,\mathbf g_\text{eff}\cdot d\mathbf r$: roll and heave modulate it through the tilt (projection of the
hot and cold columns), the heave (scale of $g$) and the dynamic terms, which is what the rolling tests and the
heavy-sea scenarios measure.

**Limits** (A-PRO-08, A-TH-07). Motion imposed, not computed, and not affected by the plant; rigid hull; no surge,
sway or yaw; regular sea with sinusoids (irregular only through external signals); Coriolis absent from the 1-D
balances; levels (pressurizer, U-tube SG) are measured along the ship's $z$ axis and their head uses the $z$
component of $\mathbf g_\text{eff}$ at one point: the free surface does not tilt with the field and there is no
sloshing.

**Examples:** `Environment.Examples.TestShipMotion` (field at the origin and at an off-axis point);
`ThermalHydraulics.Examples.TestColumnHeel`, `TestColumnRolling` (tests in `scripts/test_gravity.py`).

---

## 2. Reactor

Package `SeaCore.Reactor`: neutronics (not in the MSL, written explicitly), fuel thermal model, rods, protections,
and the assembled core `Core`. Types in `Reactor.Types`: `Reactivity` (unit 1), `RelativePower`,
`AtomicDensity` [1/m³], `NeutronFlux` [1/(m²·s)], `MicroscopicCrossSection` [m²].

### 2.1 `Components.PointKinetics`

Point kinetics with $G$ delayed-neutron precursor groups in normalised variables.

| Kind | Name | Description |
|---|---|---|
| parameter | `dati` (`Data.Kinetics`) | $\beta$, $a_i$, $\lambda_i$, $\Lambda$, $G$ (default `U235_6groups`) |
| parameter | `n_start`, `inizioStazionario` | initial power; precursors in equilibrium (requires $\rho(0)=0$) |
| parameter | `n_min` | lower bound used in the inverse period |
| parameter | `S` [1/s] | normalised neutron source (0 = none) |
| input | `rho` | total reactivity |
| output | `n` | relative fission power |
| states | `n`, `c[G]` | normalised precursors, $c_i=C_i\Lambda\lambda_i/\beta_i$ ($c_i=n$ at equilibrium) |
| variable | `periodoInverso` | $1/T=\dot n/\max(n,n_\text{min})$ |

**Equations** ($\beta_i=a_i\beta$):
$$\frac{dn}{dt}=\frac{\rho-\beta}{\Lambda}\,n+\sum_{i=1}^{G}\frac{\beta_i}{\Lambda}c_i+S,\qquad
\frac{dc_i}{dt}=\lambda_i\,(n-c_i)$$
Initial condition $n(0)=n_\text{start}$, and $c_i(0)=n_\text{start}$ if stationary. With a source $S>0$ a
subcritical reactor settles at $n=S\Lambda/(-\rho)$ instead of decaying without limit (A-NEU-09, L-03).

Data records: `U235_6groups` (Keepin 1965: $\beta=0.0065$, $a=\{0.033,0.219,0.196,0.395,0.115,0.042\}$,
$\lambda=\{0.0124,0.0305,0.111,0.301,1.14,3.01\}$ 1/s, $\Lambda=2\cdot10^{-5}$ s) and `U235_1group`
(one equivalent group, $1/\lambda=\sum a_i/\lambda_i$, $\lambda=0.07672$ 1/s).

### 2.2 `Components.DecayHeat`

Total thermal power = prompt fission part + fission-product decay heat, with $J$ exponential groups.

| Kind | Name | Description |
|---|---|---|
| parameter | `dati` (`Data.Decay`) | fractions $E_j$, constants $\lambda_j$ (default `ANS73_11groups`, REF-46) |
| parameter | `n_start` | historical power: groups initialised at equilibrium (infinite irradiation) |
| input | `n` | relative fission power |
| output | `q` | total relative thermal power ($q=n$ at steady state) |
| states | `H[J]` | relative decay power per group |

**Equations:**
$$\frac{dH_j}{dt}=\lambda_j\,(E_j\,n-H_j),\qquad H_j(0)=E_j\,n_\text{start}$$
$$q=\Bigl(1-\sum_j E_j\Bigr)n+\sum_j H_j$$
After a shutdown from steady state, $q(t)=\sum_j E_j e^{-\lambda_j t}$. With `ANS73_11groups`,
$\sum E_j\approx0.070$ (about 1.3 % at 1 h and 0.5 % at 1 day).

### 2.3 `Components.XenonIodine`

I-135 / Xe-135 chain and xenon reactivity.

| Kind | Name | Description |
|---|---|---|
| parameter | `dati` (`Data.Xenon`) | $\gamma_I$, $\gamma_X$, $\lambda_I$, $\lambda_X$, $\sigma_X$, $\nu$, $\Sigma_f$, $\phi_\text{nom}$ |
| parameter | `inizioEquilibrio` | equilibrium with `n_start` at $t=0$, or clean core $I=X=0$ |
| parameter | `quasiStatico` | `true`: I and Xe always in equilibrium with the current power (steady-state maps) |
| input | `n` | relative fission power |
| output | `rho_Xe` | xenon reactivity (negative) |
| states | `I`, `X` [1/m³] | iodine and xenon densities |

**Equations** ($\phi=\phi_\text{nom}\max(n,0)$):
$$\frac{dI}{dt}=\gamma_I\Sigma_f\phi-\lambda_I I,\qquad
\frac{dX}{dt}=\gamma_X\Sigma_f\phi+\lambda_I I-\lambda_X X-\sigma_X\phi X$$
$$\rho_{Xe}=-\frac{\sigma_X X}{\nu\Sigma_f}$$
(with `quasiStatico` the left-hand sides are zero). At equilibrium
$\rho_{Xe}=-\frac{\gamma_I+\gamma_X}{\nu}\,\frac{\sigma_X\phi}{\lambda_X+\sigma_X\phi}$, independent of $\Sigma_f$
(about −2200 pcm at nominal power with the defaults).

### 2.4 `Components.SamariumPromethium`

Pm-149 / Sm-149 chain (enabled in `Core` with `samario=true`).

| Kind | Name | Description |
|---|---|---|
| parameter | `dati` (`Data.Samarium`), `dxe` (`Data.Xenon`) | $\gamma_{Pm}$, $\lambda_{Pm}$, $\sigma_{Sm}$; $\nu$, $\Sigma_f$, $\phi_\text{nom}$ |
| input / output | `n` / `rho_Sm` | relative power / samarium reactivity |
| states | `Pm`, `Sm` [1/m³] | densities |

**Equations:**
$$\frac{dPm}{dt}=\gamma_{Pm}\Sigma_f\phi-\lambda_{Pm}Pm,\qquad
\frac{dSm}{dt}=\lambda_{Pm}Pm-\sigma_{Sm}\phi\,Sm,\qquad
\rho_{Sm}=-\frac{\sigma_{Sm}Sm}{\nu\Sigma_f}$$
At equilibrium $\rho_{Sm}=-\gamma_{Pm}/\nu$ (about −465 pcm) independent of the flux; after shutdown it falls to
$-\frac{\gamma_{Pm}}{\nu}\bigl(1+\sigma_{Sm}\phi/\lambda_{Pm}\bigr)$ without recovery (Sm-149 is stable).

### 2.5 `Components.Feedbacks`

Doppler and moderator temperature feedback.

| Kind | Name | Description |
|---|---|---|
| parameter | `dati` (`Data.Feedbacks`) | $\alpha_D=-2.5$ pcm/K, $\alpha_M=-20$ pcm/K, $T_{f,\text{rif}}$, $T_{m,\text{rif}}$, `dopplerRadice` |
| inputs | `Tf`, `Tm` [K] | mean fuel and moderator temperatures |
| output | `rho` | feedback reactivity $\rho_D+\rho_M$ |

**Equations:**
$$\rho_M=\alpha_M(T_m-T_{m,\text{rif}})$$
$$\rho_D=\begin{cases}\alpha_D(T_f-T_{f,\text{rif}}) & \text{linear (default)}\\[2pt]
2\alpha_D\sqrt{T_{f,\text{rif}}}\bigl(\sqrt{T_f}-\sqrt{T_{f,\text{rif}}}\bigr) & \texttt{dopplerRadice=true}\end{cases}$$
The square-root form has slope $\alpha_D$ at $T_{f,\text{rif}}$ and a coefficient decreasing as $1/\sqrt{T_f}$.

### 2.6 `Components.Fuel`

Lumped fuel (fuel + gap + cladding) thermal model with $N$ axial nodes.

| Kind | Name | Description |
|---|---|---|
| parameters | `nNodi`, `C`, `UA`, `forma[N]` | nodes, total heat capacity, total fuel–coolant conductance, axial power shape ($\sum=1$) |
| parameters | `inizioStazionario`, `T_start` | initial steady state, or uniform initial temperature |
| input | `P` [W] | thermal power deposited in the fuel |
| connector | `heatPorts[N]` (HeatPort_b) | towards the coolant nodes |
| output | `T_media` [K] | mean fuel temperature weighted with the power shape |
| states | `T[N]` | node temperatures |

**Equations** (node $i$, $T_{c,i}$ = temperature of the heat port):
$$\frac{C}{N}\frac{dT_i}{dt}=f_i\,P+\dot Q_i,\qquad \dot Q_i=\frac{UA}{N}(T_{c,i}-T_i),\qquad
T_\text{media}=\sum_i f_iT_i$$
Time constant of each node $\tau=C/UA$. In `Data.Core`: $UA=P_\text{nom}/\Delta T_\text{comb,nom}$ with
$\Delta T_\text{comb,nom}=350$ K and $C=\tau_\text{comb}\,UA$ with $\tau_\text{comb}=5$ s.

### 2.7 `Components.cosineShape` (function)

Truncated-cosine axial power shape integrated over $N$ equal nodes (inputs `nNodi`, active height `H`,
extrapolated height `H_e`; output `forma[N]`, $\sum=1$):
$$q'(z)\propto\cos\frac{\pi(z-H/2)}{H_e},\qquad
f_i=\frac{\sin\bigl(\pi(z_i-H/2)/H_e\bigr)-\sin\bigl(\pi(z_{i-1}-H/2)/H_e\bigr)}{2\sin\bigl(\pi H/(2H_e)\bigr)},\quad z_i=iH/N$$
Axial peaking factor $\dfrac{\pi H/(2H_e)}{\sin(\pi H/(2H_e))}$ (1.38 with the default data).

### 2.8 `Components.ControlRods`

Rate-limited rod positioner, S-shaped integral worth curve, scram.

| Kind | Name | Description |
|---|---|---|
| parameter | `dati` (`Data.Rods`) | worth $W_\text{tot}=0.08$, speed $v_\text{max}=1/300$ 1/s, scram speed $v_\text{scram}=1/2.5$ 1/s, release delay 0.2 s, positioner band 0.005 |
| parameter | `z_start` | initial withdrawal (0 inserted, 1 withdrawn) |
| inputs | `z_cmd`, `scram` (Boolean, must latch) | commanded withdrawal; scram |
| outputs | `rho`, `z` | rod reactivity with respect to all rods in (0…$W_\text{tot}$); current withdrawal |
| state | `z_state` | position |

**Equations:**
$$\frac{dz}{dt}=\begin{cases}-v_\text{scram} & \text{scram and } t\ge t_\text{scram}+t_\text{rilascio},\ z>0\\[2pt]
v_\text{max}\,\mathrm{sat}_{[-1,1]}\!\left(\dfrac{\mathrm{sat}_{[0,1]}(z_\text{cmd})-z}{b}\right) & \text{otherwise}\end{cases}$$
$$\rho_\text{barre}(z)=W_\text{tot}\left(z-\frac{\sin 2\pi z}{2\pi}\right)$$
i.e. differential worth $\propto\sin^2(\pi z)$, maximum at mid-stroke.

### 2.9 `Components.ScramLogic`

Latching protection logic.

| Kind | Name | Description |
|---|---|---|
| parameters | `n_max=1.18`, `T_uscita_max=603.15 K`, `portata_min=0.85`, `t_abilitazione` | trip thresholds; automatic trips enabled after this time |
| inputs | `n`, `T_uscita`, `portata` (relative), `manuale` (Boolean) | |
| output | `scram` (Boolean) | stays true once set |
| variables | `causa` (0 none, 1 power, 2 temperature, 3 flow, 4 manual), `t_trip` (−1 if none) | first cause and time |

**Logic:**
$$\text{scram}=\text{pre(scram)}\lor\text{manuale}\lor\bigl[t\ge t_\text{abil}\land(n>n_\text{max}\lor T_\text{out}>T_\text{max}\lor \dot m_\text{rel}<\dot m_\text{min})\bigr]$$

### 2.10 `Core` — assembled PWR core

Neutronics + fuel + coolant channel + rods + protections, with fluid ports. Used by both primary circuits.

| Kind | Name | Description |
|---|---|---|
| package | `Medium` | coolant (default StandardWater) |
| parameters | `dn` (`Data.Core`), `dcin`, `ddec`, `dxe`, `dfb`, `dbarre`, `dsm` | data records (§2.1–2.9) |
| parameters | `nNodi`, `forma` | axial nodes; power shape (default `cosineShape`) |
| parameters | `n_start`, `z_barre_start`, `xenoEquilibrio`, `xenoQuasiStatico`, `samario` | initial state and options |
| parameters | `n_max`, `T_uscita_max`, `portata_min` | protection thresholds |
| parameter (computed) | `rho_bias` (`fixed=false`) | balancing reactivity: total reactivity zero at $t=0$ |
| connectors | `port_a` (bottom, inlet), `port_b` (top, outlet) | coolant |
| inputs | `z_cmd`, `scram_manuale` | rod command (must equal `z_barre_start` at $t=0$); manual scram |
| output | `P_termica` [W] | total thermal power |
| diagnostics | `n`, `rho_totale`, `T_ingresso`, `T_uscita`, `T_moderatore`, `T_combustibile`, `portata_rel` | |

Sub-components: `cinetica` (2.1), `decadimento` (2.2), `xeno` (2.3), `samarioPromezio` (2.4, conditional),
`combustibile` (2.6), `retroazioni` (2.5), `barre` (2.8), `protezioni` (2.9), `refrigerante`
(`ThermalHydraulics.Pipe`, §3.1, between `dn.r_ingresso` and `dn.r_uscita`).

**Equations:**
$$\rho=\rho_\text{barre}+\rho_D+\rho_M+\rho_{Xe}+\rho_{Sm}+\rho_\text{bias},\qquad \rho(0)=0\ \text{(defines }\rho_\text{bias})$$
$$P_\text{termica}=P_\text{nom}\,q,\qquad P_\text{fuel}=(1-f_\text{mod})P_\text{termica},\qquad
\dot Q_{\text{direct},i}=f_\text{mod}\,f_i\,P_\text{termica}$$
($f_\text{mod}=0.026$: slowing-down and gamma heating deposited directly in the coolant, same axial shape). Fuel node
$i$ exchanges with coolant node $i$. Moderator temperature (trapezoidal mean of inlet and node temperatures):
$$T_m=\frac{1}{N}\Bigl(\tfrac12T_\text{in}+\sum_{i=1}^{N-1}T_i+\tfrac12T_N\Bigr)$$
(with $N=1$: $(T_\text{in}+T_\text{out})/2$). Protections receive $n$, $T_\text{out}=T_N$ and
$\dot m_1/\dot m_\text{nom}$.

`Data.Core` (design point): $P_\text{nom}=180$ MW, $p=15.5$ MPa, $T_\text{in}/T_\text{out}=280/310$ °C,
$\dot m_\text{nom}=1120$ kg/s, active height 1.2 m, extrapolation distance 0.1 m, flow area 1 m²,
$\Delta p_\text{nom}=60$ kPa.

**Examples and tests:** `Reactor.Examples` (kinetics against analytical solutions, decay heat, xenon, fuel,
feedbacks, rods, scram, assembled core): `scripts/test_neutronics.py`, `test_fuel_rods.py`, `test_core.py`.

---

## 3. ThermalHydraulics

Package `SeaCore.ThermalHydraulics`: reusable fluid components that feel the ship motion (through
`outer Environment.ShipMotion nave`) and the friction and heat transfer correlations. They use the MSL
`FluidPort`s, so MSL sources, sensors, valves and pumps can be connected directly. Valves are the MSL ones
(`Modelica.Fluid.Valves.ValveCompressible/ValveIncompressible` with a $K_v$ sizing; tests in `test_valve.py`).

**Enumerations** (`Types`):
- `Initialization`: `Regime` (zero derivatives of $p$, $h$ and, with inertia, $\dot m$), `RegimePressione`
  (pressure and flow at steady state, $h=h_\text{start}$: needed at zero flow), `ValoriStart` (all at start values);
- `HeatTransferModel`: `Ideale` (heat port at fluid temperature), `Costante` ($\alpha_\text{nom}$),
  `DittusBoelter` (single phase), `Bifase` (single phase + Chen + Groeneveld, once-through SG);
- `FrictionModel`: `Nominale` (quadratic, scaled from $\Delta p_\text{nom}$), `Darcy` (Darcy–Weisbach with IF97
  properties, Friedel in two phase, Ito in coils);
- `TwoPhaseFrictionModel`: `FriedelIto` (default) or `Colombo` (helical-coil correlation fitted on SIET data).

### 3.1 `Pipe` — finite-volume pipe with effective gravity

The core fluid component: used for the reactor coolant channel, the primary legs and downcomer, the shell and tube
sides of the steam generators, the PRHRS. Staggered grid: $N$ control volumes (mass and energy balances) and $N+1$
flow segments (momentum), with half segments at the two ends.

| Kind | Name | Description |
|---|---|---|
| package | `Medium` | two-phase medium (saturation functions needed) |
| outer | `nave` | `Environment.ShipMotion` |
| geometry | `nNodi`, `r_a[3]`, `r_b[3]`, `L`, `A`, `D_h`, `A_scambio`, `D_spira` | nodes; port positions (ship frame); path length ($\ge|r_b-r_a|$); total flow area; hydraulic diameter of one channel; heat-transfer area; coil diameter (0 = straight) |
| friction | `attrito`, `dp_nom`, `m_flow_nom`, `m_flow_small`, `attritoBifase` | model; nominal drop and flow (`Nominale`); regularisation flow; two-phase correlation (`Darcy`) |
| heat transfer | `scambio`, `alpha_nom`, `n_Pr`, `x_dryout` (0.85), `dx_dryout` (0.02) | model; constant coefficient; Pr exponent (0.4 heated, 0.3 cooled); dryout quality and blend half-width |
| dynamics | `momentoDinamico`, `pressioneRelativa` | fluid inertia on inner segments; pressure states relative to `p_a_start` (stagnant branches) |
| initialization | `inizializzazione`, `p_a_start`, `p_b_start`, `T_start`, `h_start`, `h_start_nodi[N]`, `m_flow_start` | |
| connectors | `port_a`, `port_b` (FluidPort), `heatPorts[N]` (HeatPort_a) | |
| states | `medium[i].p`, `medium[i].h` (or `dp_stato[i]`); `m_flow[j]` if `momentoDinamico` | |
| outputs (variables) | `m_flow[N+1]`, `H_flow[N+1]`, `Q_flow[N]`, `Q_tot`, `dp`, `dp_attrito`, `dp_gravita`, `alpha[N]`, `Re`, `Pr`, `x[N]` (equilibrium quality), `M`, `U` | |

**Mass and energy balances** (volume $i$, $V_i=AL/N$; kinetic and potential energy neglected):
$$\frac{dM_i}{dt}=\dot m_i-\dot m_{i+1},\qquad \frac{dU_i}{dt}=\dot H_i-\dot H_{i+1}+\dot Q_i,\qquad
M_i=V_i\rho_i,\ U_i=M_iu_i$$
Upwind enthalpy flows, blended near zero flow without events ($\epsilon=\dot m_\text{small}$):
$$\dot H_j=\dot m_j\cdot\mathrm{regStep}\bigl(\dot m_j,\ h_\text{up},\ h_\text{down},\ \epsilon\bigr)$$
with the `inStream` enthalpies of the ports at the two ends.

**Momentum balance** on segment $j$ (from upstream point $\mathbf r_u$ to downstream point $\mathbf r_d$, length
$L_j$; $L_1=L_{N+1}=L/2N$, inner $L_j=L/N$):
$$\frac{L_j}{A}\frac{d\dot m_j}{dt}=p_\text{up}-p_\text{down}+\underbrace{\rho_j\,\mathbf g_\text{eff}\!\left(\tfrac{\mathbf r_u+\mathbf r_d}{2}\right)\cdot(\mathbf r_d-\mathbf r_u)}_{\Delta p_{g,j}}-\Delta p_{f,j}$$
The left-hand side is present only on inner segments with `momentoDinamico=true`; the end half-segments are always
quasi-static. Since $\mathbf g_\text{eff}$ is affine in $\mathbf r$, its value at the midpoint gives the exact line
integral. Segment density: node density at the ends, mean of the two adjacent nodes inside. Coriolis acts
perpendicular to the axis and does not enter the 1-D balance.

**Friction.**
- `Nominale`: $\Delta p_{f,j}=\Delta p_\text{nom}\dfrac{L_j}{L}\,\dfrac{\mathrm{regSquare}(\dot m_j,\epsilon)}{\dot m_\text{nom}^2}$
  (independent of density: for single-phase circuits).
- `Darcy`: $\Delta p_{f,j}=K_j\,L_j\,\mathrm{regSquare}(\dot m_j,\epsilon)$ with $K_j$ from
  `Correlations.frictionGradient` (§3.6), evaluated with the flow of the segment and the properties of each adjacent
  node, then averaged (each segment remains one scalar equation).

**Heat transfer** (node $i$, wall temperature $T_{w,i}$ = heat-port temperature):
- `Ideale`: $T_{w,i}=T_i$;
- `Costante`, `DittusBoelter`: $\dot Q_i=\alpha_i\dfrac{A_\text{scambio}}{N}(T_{w,i}-T_i)$ with, for Dittus–Boelter,
  $$\mathrm{Nu}=k_\text{coil}\bigl[(0.023\,\mathrm{Re}^{0.8}\mathrm{Pr}^{n})^4+3.66^4\bigr]^{1/4},\quad
  \alpha=\mathrm{Nu}\,k/D_h,\quad \mathrm{Re}=\frac{\bar{\dot m}D_h}{A\mu},\ \bar{\dot m}=\sqrt{\bigl(\tfrac{\dot m_i+\dot m_{i+1}}{2}\bigr)^2+\epsilon^2}$$
  ($k_\text{coil}$ from `helicalHeatTransferFactor`; IF97 transport properties of the node);
- `Bifase`: $\dot Q_i=\dfrac{A_\text{scambio}}{N}\,q''(\dots)$ from `Correlations.wallHeatFlux` (§3.6), with the
  same single-phase coefficient computed with fluid properties in single phase and with saturated-liquid properties in
  two phase.

With `Darcy` or `Bifase` the node also computes saturation properties and the equilibrium quality
$x_i=(h_i-h_l)/(h_v-h_l)$ ($<0$ subcooled, $>1$ superheated) and the McAdams homogeneous viscosity
$\mu=1/\bigl(x/\mu_v+(1-x)/\mu_l\bigr)$ in two phase.

**Ports:** $\dot m_{a}=\dot m_1$, $\dot m_{b}=-\dot m_{N+1}$, $h_{\text{out},a}=h_1$, $h_{\text{out},b}=h_N$.

**Numerical notes.** With `momentoDinamico=true` the acoustic modes of water make the simulation very slow. In
stagnant branches use `pressioneRelativa=true` (pressure resolved on the Pa scale) with
$\dot m_\text{small}=10^{-3}\dot m_\text{nom}$; otherwise $\dot m_\text{small}\approx0.1\,\dot m_\text{nom}$.

### 3.2 `Volume` — mixed volume with N ports

Perfectly mixed plenum or junction; the state pressure is at the centre $\mathbf r$, each port sees the hydrostatic
head from the centre.

| Kind | Name | Description |
|---|---|---|
| parameters | `nPorts`, `V`, `r[3]`, `r_porte[nPorts,3]`, `m_flow_small` | |
| initialization | `inizializzazione`, `p_start`, `T_start`, `h_start` | |
| connectors | `ports[nPorts]` (FluidPorts_b; an unconnected port is closed), `heatPort` (at the fluid temperature) | |
| variables | `medium` (state), `M`, `U`, `mb_flow`, `Hb_flow`, `dp_porte[nPorts]` | |

**Equations:**
$$\frac{dM}{dt}=\sum_k\dot m_k,\qquad \frac{dU}{dt}=\sum_k\dot m_k\,\mathrm{regStep}(\dot m_k,h_{\text{in},k},h,\epsilon)+\dot Q,\qquad
M=V\rho,\ U=Mu$$
$$p_k=p+\rho\,\mathbf g_\text{eff}\!\left(\tfrac{\mathbf r+\mathbf r_k}{2}\right)\cdot(\mathbf r_k-\mathbf r),\qquad T_\text{heatPort}=T$$
Limits: uniform density (no stratification), no trace substances.

### 3.3 `Pump` — centrifugal pump with mechanical flange

| Kind | Name | Description |
|---|---|---|
| nominal point | `m_flow_nom`, `dp_nom`, `w_nom`, `d_nom`, `eta_nom` (0.85) | |
| curve shape | `H0_rel` (1.25, shut-off head / nominal), `C0_rel` (0.5, torque at zero flow / nominal) | |
| mechanics | `J` | impeller, shaft and flywheel inertia (motor rotor separate) |
| regularisation | `m_flow_small`, `nu_small` | heating near zero flow; $\nu|\nu|$ near zero (parallel pumps with stopped rotors) |
| initialization | `inizializzazione`, `w_start`, `m_flow_start` | `Regime`: $\dot\omega=0$ |
| connectors | `port_a` (suction), `port_b` (discharge), `flange` (Flange_a, towards the motor) | |
| variables | `w`, `tau_idr`, `W_albero`, `W_idr`, `dp`, `V_flow`, `alfa`, `nu`, `dh` | |

**Equations** ($\alpha=\omega/\omega_\text{nom}$, $\nu=Q/Q_\text{nom}$, $Q=\dot m/\rho_\text{suction}$,
$\tau_\text{nom}=Q_\text{nom}\Delta p_\text{nom}/(\eta_\text{nom}\omega_\text{nom})$):
$$\Delta p=\Delta p_\text{nom}\frac{\rho}{\rho_\text{nom}}\Bigl[H_0\,\alpha|\alpha|-(H_0-1)\,\nu|\nu|\Bigr]$$
$$\tau_\text{idr}=\tau_\text{nom}\frac{\rho}{\rho_\text{nom}}\Bigl[C_0\,\alpha|\alpha|+(1-C_0)\,\alpha\nu\Bigr]$$
(with `nu_small`>0, $\nu|\nu|\to\nu\sqrt{\nu^2+\nu_\text{small}^2}$). Shaft: $J\dot\omega=\tau_\text{flange}-\tau_\text{idr}$.
No mass storage; all shaft power heats the fluid:
$$\Delta h=\frac{\tau_\text{idr}\,\omega}{\sqrt{\dot m^2+\dot m_\text{small}^2}},\qquad h_{\text{out},b}=h_{\text{in},a}+\Delta h$$
Both curves satisfy the affinity laws and pass through the nominal point with efficiency $\eta_\text{nom}$. Left
free, the flange gives the coast-down. Limits: first quadrant and moderate reverse flow (no four-quadrant homologous
curves), no cavitation.

### 3.4 `PlaneWall` — thin wall with heat capacity

| Kind | Name | Description |
|---|---|---|
| parameters | `nNodi`, `A`, `s`, `lambda` (16 W/m/K), `rho` (8000), `c` (500) | area of one face, thickness, material |
| initialization | `regimeIniziale`, `T_start`, `T_start_nodi` | |
| connectors | `heatPorts_a[N]`, `heatPorts_b[N]` | the two faces |
| variables | `T[N]`, `Q_ab` | |

**Equations** ($C=\rho cAs$, $G=\lambda A/s$; half thickness between face and node):
$$\frac{C}{N}\frac{dT_i}{dt}=\dot Q_{a,i}+\dot Q_{b,i},\qquad \dot Q_{a,i}=\frac{2G}{N}(T_{a,i}-T_i),\qquad \dot Q_{b,i}=\frac{2G}{N}(T_{b,i}-T_i)$$
At steady state the face-to-face resistance is $1/G$. No axial conduction; error vs. the cylindrical formula
$O(s/D)$.

### 3.5 `HeatExchanger` — two-fluid exchanger

Two `Pipe`s with convection (`lato1`, `lato2`, `scambio` default `DittusBoelter`) and a `PlaneWall` (`parete`), same
`nNodi`. In counter-flow (`controcorrente=true`) node $i$ of side 1 faces node $N+1-i$ of side 2.

| Kind | Name | Description |
|---|---|---|
| parameters | `nNodi`, `controcorrente`, `scambio`, `L` | |
| side 1 / side 2 | `r_a1`, `r_b1`, `A1`, `D_h1`, `dp_nom1`, `m_flow_nom1`, `p_start1`, `T_start1` (and `…2`) | |
| wall | `A_parete` (default wetted perimeter of side 1 × L), `s_parete`, `lambda_parete` | |
| connectors | `port_a1`, `port_b1`, `port_a2`, `port_b2` | |
| variable | `Q_12` | power from side 1 to side 2 |

Equations: those of §3.1 and §3.4. Single phase only (boiling and condensation have dedicated models). Verified
against ε-NTU in `test_heat_exchanger.py`.

### 3.6 `Correlations` (functions)

**`darcyFactor(Re)`** — smooth-pipe Darcy factor (same form and blend as MSL Friedel):
$$f=\frac{64}{\mathrm{Re}}\,s_{1025\to1075}+\left[0.86859\ln\frac{\mathrm{Re}}{1.964\ln\mathrm{Re}-3.8215}\right]^{-2}s_{1075\to1025}$$
($s$ = MSL `Stepsmoother` laminar–turbulent blend).

**`helicalFrictionFactor(Re, D, D_spira)`** — Ito (1959), $k=f_c/f_s=[\mathrm{Re}(r/R)^2]^{0.05}$ with a smooth
maximum with 1 below the validity range: $k=\tfrac12\bigl(a+1+\sqrt{(a-1)^2+10^{-4}}\bigr)$, $a=[\mathrm{Re}(D/D_\text{spira})^2]^{0.05}$.

**`twoPhaseFrictionGradient`** (Friedel × Ito): with $G=\dot m/A$,
$$K=\frac{f(\mathrm{Re}_{lo})\;k_\text{Ito}(\mathrm{Re}_\text{hom})\;\Phi^2_\text{Friedel}}{2D_hA^2\rho_l},\qquad
\frac{dp}{dL}=K\,\dot m|\dot m|$$
with $\mathrm{Re}_{lo}=GD_h/\mu_l$, $\mathrm{Re}_\text{hom}=GD_h/\mu_\text{hom}$, Friedel multiplier from the MSL
(`TwoPhaseMultiplierFriedel`).

**`twoPhaseFrictionGradientColombo`** (coils only, REF-41, Eq. 5.19):
$$\Phi_l^2=0.13\,\Phi^2_{LM}\,\mathrm{De}_l^{0.15}\left(\frac{\rho_m}{\rho_l}\right)^{-0.37},\quad
\Phi^2_{LM}=1+\frac{10}{\chi}+\frac{1}{\chi^2},\quad
\chi^2=\left(\frac{1-x}{x}\right)^{1.8}\frac{\rho_v}{\rho_l}\left(\frac{\mu_l}{\mu_v}\right)^{0.2}$$
$$\mathrm{Re}_l=\frac{G(1-x)D_h}{\mu_l},\quad \mathrm{De}_l=\mathrm{Re}_l\sqrt{D_h/D_\text{spira}},\quad
f_l=0.304\,\mathrm{Re}_l^{-0.25}+0.029\sqrt{D_h/D_\text{spira}},\quad
K=\Phi_l^2\,\frac{f_l(1-x)^2}{2D_hA^2\rho_l}$$
($\rho_m$ homogeneous density).

**`frictionGradient`** — the function called by `Pipe` with `attrito=Darcy`:
- single phase ($x\le0$ or $x\ge1$): $K=f(\mathrm{Re})\,k_\text{Ito}(\mathrm{Re})/(2D_hA^2\rho)$ with fluid properties;
- $0<x<\delta$ ($\delta=0.02$): linear blend between the saturated-liquid limit and the two-phase value at $x=\delta$
  (Friedel has infinite slope $\propto x^{0.685}$ at $x=0$);
- $1-\delta<x<1$: linear blend towards the saturated-vapour limit (slope $\propto(1-x)^{0.24}$);
- otherwise the two-phase gradient (`FriedelIto` or, in coils, `Colombo`).

**`helicalHeatTransferFactor(D, D_spira)`** — Jeschke: $k_\text{coil}=1+3.5\,D/D_\text{spira}$ (1 for straight
tubes).

**`wallHeatFlux`** — wall-to-fluid heat flux $q''$ for the `Bifase` model (once-through SG), blended without events:

1. Subcooled liquid, $x\le0$ (Chen extended to subcooled boiling, Butterworth):
   $q''=\alpha_{1f}(T_w-T_b)+S\,h_{nb}\,(T_w-T_\text{sat})^+$.
2. Saturated boiling, $0<x<x_\text{dryout}$ (Chen 1966):
   $$q''_\text{Chen}=F\,h_l\,\Delta T_\text{sat}+S\,h_{nb}\,\Delta T_\text{sat}^+$$
   $$h_l=k_\text{coil}\,0.023\,\mathrm{Re}_l^{0.8}\mathrm{Pr}_l^{0.4}\frac{k_l}{D_h},\quad \mathrm{Re}_l=\frac{G(1-x)D_h}{\mu_l},\quad
   \frac1{X_{tt}}=\left(\frac{x}{1-x}\right)^{0.9}\left(\frac{\rho_l}{\rho_v}\right)^{0.5}\left(\frac{\mu_v}{\mu_l}\right)^{0.1}$$
   $$F=\max\Bigl(1,\ 2.35\,(1/X_{tt}+0.213)^{0.736}\Bigr),\qquad S=\frac{1}{1+2.53\cdot10^{-6}(\mathrm{Re}_lF^{1.25})^{1.17}}$$
   $$h_{nb}=0.00122\,\frac{k_l^{0.79}c_{p,l}^{0.45}\rho_l^{0.49}}{\sigma^{0.5}\mu_l^{0.29}h_{lv}^{0.24}\rho_v^{0.24}}\,
   \Delta T_\text{sat}^{0.24}\,\Delta p_\text{sat}^{0.75}\quad\text{(Forster–Zuber)}$$
   with $\Delta p_\text{sat}=(p_\text{sat}(T_w)-p)^+$; $x$ bounded to $[0,0.999]$ in Chen.
3. Post-dryout, $x>x_\text{dryout}$ (Groeneveld 1973, tubes):
   $$\mathrm{Nu}_v=1.09\cdot10^{-3}\Bigl[\mathrm{Re}_v\Bigl(x+\frac{\rho_v}{\rho_l}(1-x)\Bigr)\Bigr]^{0.989}\mathrm{Pr}_v^{1.41}\,Y^{-1.15},\quad
   Y=1-0.1\Bigl[\Bigl(\frac{\rho_l}{\rho_v}-1\Bigr)(1-x)\Bigr]^{0.4}$$
   $q''=h_{pdo}\,\Delta T_\text{sat}$, linearly blended to the $Y=1$ value in the last band $1-0.02<x\le1$.
4. Superheated vapour: $q''=\alpha_{1f}(T_w-T_b)$.

Transitions: $q''_\text{bifase}=\mathrm{regStep}(x-x_\text{dryout},\ h_{pdo}\Delta T_\text{sat},\ q''_\text{Chen},\ \delta x_\text{dryout})$,
then $q''=\mathrm{regStep}(x-1.05,\ \alpha_{1f}(T_w-T_b),\ q''_\text{bifase},\ 0.05)$.

**Examples and tests:** `ThermalHydraulics.Examples`: columns static, heeled, rolling and stagnant
(`test_gravity.py`), `TestVolume`, `TestPump`, `TestValve`, `TestHeatExchanger`, `TestPipeHeated`,
`TestPipeTwoPhase`, `TestPipeOnceThrough`, `BenchmarkSIETFriction` (`test_volume.py`, `test_pump.py`,
`test_valve.py`, `test_heat_exchanger.py`, `test_pipe_two_phase.py`, `test_pipe_once_through.py`,
`test_benchmark_siet.py`).

---

## 4. Primary

Package `SeaCore.Primary`: pressurizers, pump motor, the loop of the 2-loop reference, the two assembled primary
circuits and the ideal SG used to test them. Both circuits require `inner Environment.ShipMotion nave` and
`inner Modelica.Fluid.System system`.

### 4.1 `Components.Pressurizer` — two-region, non-equilibrium pressurizer (IF97)

Vertical cylinder with a **liquid** region (bottom: surge, heaters) and a **vapour** region (top: spray, losses) at
the same pressure $p$; each region has its own mass and energy balance and may leave saturation. Extends no base
class but matches `PressurizerInterface`.

| Kind | Name | Description |
|---|---|---|
| geometry | `V` (8 m³), `A` (2 m²), `H=V/A`, `r_fondo[3]` | position of the bottom (surge port) |
| exchanges | `tau_ev` (1 s), `tau_cond` (1 s), `tau_sh` (5 s), `Q_perdite`, `m_flow_small` | flashing, rainout, vapour superheat to liquid; heat losses |
| initialization | `p_start`, `livello_start` | both regions saturated |
| connectors | `port_surge` (bottom), `port_spray` (top, inflow only) | FluidPort_a |
| input | `Q_riscaldatori` [W] | heater power, into the liquid |
| variables | `p`, `V_l`, `V_v`, `livello`, `M_l`, `M_v`, `U_l`, `U_v`, `w_surge`, `w_spray`, `w_ev`, `w_cond`, `Q_int`, `M_tot`, `U_tot` | |

**Equations** ($h_{ls}$, $h_{vs}$ saturation enthalpies at $p$):
$$w_\text{ev}=\frac{M_l\,(h_l-h_{ls})^+}{(h_{vs}-h_{ls})\,\tau_\text{ev}},\qquad
w_\text{cond}=\frac{M_v\,(h_{vs}-h_v)^+}{(h_{vs}-h_{ls})\,\tau_\text{cond}},\qquad
\dot Q_\text{int}=\frac{M_v\,(h_v-h_{vs})^+}{\tau_\text{sh}}$$
$$\frac{dM_l}{dt}=w_\text{surge}+w_\text{cond}-w_\text{ev},\qquad \frac{dM_v}{dt}=w_\text{spray}+w_\text{ev}-w_\text{cond}$$
$$\frac{dU_l}{dt}=w_\text{surge}h_\text{surge}+w_\text{cond}h_{ls}-w_\text{ev}h_{vs}+\dot Q_\text{risc}+\dot Q_\text{int}-p\frac{dV_l}{dt}$$
$$\frac{dU_v}{dt}=w_\text{spray}h_\text{spray}-w_\text{cond}h_{ls}+w_\text{ev}h_{vs}-\dot Q_\text{perdite}-\dot Q_\text{int}+p\frac{dV_l}{dt}$$
$$V_l+V_v=V,\quad M_l=V_l\rho_l,\ M_v=V_v\rho_v,\quad \text{livello}=V_l/A$$
($h_\text{surge}$, $h_\text{spray}$ upwind with `regStep`). Ports:
$$p_\text{surge}=p+\rho_l\,\mathbf g_\text{eff}\bigl(\mathbf r_\text{fondo}+(0,0,\text{livello}/2)\bigr)\cdot(0,0,-\text{livello}),\qquad p_\text{spray}=p$$
$\tau_\text{sh}$ governs the pressure rise on an insurge (between the adiabatic limit $\tau_\text{sh}\to\infty$ and
always-saturated vapour $\tau_\text{sh}\to0$). Limits: no wall condensation; free surface always perpendicular
to ship $z$. A warning is issued if the level leaves 5–95 %.

### 4.2 `Components.LinearPressurizer` — linearised version

Same equations as 4.1 with properties **linearised around `p_start`** (IF97 derivatives computed once as
parameters): no IF97 calls and no phase events during the simulation (simplification Z1b of the iPWR). Valid about
13–17 MPa (warning outside 12–18.5 MPa).
$$h_{ls}=h_{ls,0}+\frac{dh_{ls}}{dp}(p-p_0),\quad h_{vs}=h_{vs,0}+\frac{dh_{vs}}{dp}(p-p_0)$$
$$\rho_l=\rho_{l,0}+\frac{\partial\rho}{\partial p}\Big|_{l}(p-p_0)+\frac{\partial\rho}{\partial h}\Big|_{l}(h_l-h_{ls,0}),\qquad
\rho_v=\rho_{v,0}+\frac{\partial\rho}{\partial p}\Big|_{v}(p-p_0)+\frac{\partial\rho}{\partial h}\Big|_{v}(h_v-h_{vs,0})$$
$U_l=M_lh_l-pV_l$, $U_v=M_vh_v-pV_v$. States: $p$, $V_l$, $h_l$, $h_v$. Same connectors as 4.1.

### 4.3 `Components.PressurizerInterface` (partial)

Common interface of 4.1 and 4.2 (`constrainedby` in `IntegralPrimary`): the parameters `V`, `A`, `r_fondo`,
`tau_ev`, `tau_cond`, `tau_sh`, `Q_perdite`, `m_flow_small`, `p_start`, `livello_start`; ports `port_surge`,
`port_spray`; input `Q_riscaldatori`; variables `p`, `V_l`, `livello`, `M_tot`, `U_tot`, `w_surge`, `w_spray`.

### 4.4 `Components.SimpleInductionMotor`

Linear part of the torque–speed curve of an induction motor near synchronism (primary pump motors).

| Kind | Name | Description |
|---|---|---|
| parameters | `w_nom`, `tau_nom`, `s_nom` (0.01) | |
| input | `acceso` (Boolean) | supply on/off |
| connector | `flange` (Flange_b) | towards the pump |
| variables | `w`, `tau`, `P_el` | speed, torque, absorbed (air-gap) power |

$$\omega_\text{sinc}=\frac{\omega_\text{nom}}{1-s_\text{nom}},\qquad k=\frac{\tau_\text{nom}}{\omega_\text{sinc}-\omega_\text{nom}},\qquad
\tau=\begin{cases}k(\omega_\text{sinc}-\omega)&\text{acceso}\\0&\text{otherwise}\end{cases},\qquad P_\text{el}=\tau\,\omega_\text{sinc}$$
No inertia of its own (it is in the pump's `J`).

### 4.5 `Components.IdealSG`

Ideal heat sink for testing the primary independently of the SG model: $n$ conductors $UA/n$ to a prescribed
temperature.

| Kind | Name | Description |
|---|---|---|
| parameters | `n`, `UA` | |
| connector | `heatPorts[n]` (HeatPort_b) | towards the primary tubes / shell |
| input | `T_sec` [K] | secondary (saturation) temperature |
| variable | `Q` | power received by the secondary |

$$\dot Q_i=\frac{UA}{n}(T_{p,i}-T_\text{sec})$$

### 4.6 `Components.Loop` — one loop of the 2-loop reference

Path: vessel outlet nozzle → `gambaCalda1` (Pipe) → `giunzione` (Volume, surge-line branch) → `gambaCalda2` →
`gvSalita` and `gvDiscesa` (U-tube legs, `Pipe` with `nGV` nodes each, `heatPorts_gv`) → `gambaFredda1` → `pompa`
(Pump, §3.3) driven by `motore` (§4.4) → `gambaFredda2` → vessel inlet nozzle.

| Kind | Name | Description |
|---|---|---|
| parameters | `dp` (`Data.LoopPrimary`), `lato` (+1 port loop, −1 mirrored starboard loop), `pompaRegime`, `w_pompa_start`, `m_flow_start`, `scambioGV`, `m_flow_small_rel` | |
| connectors | `port_a` (from vessel outlet), `port_b` (to vessel inlet), `port_surge` (junction; closed if unconnected), `heatPorts_gv[2·nGV]` (first the up leg from the bottom, then the down leg from the top) | |
| input | `pompa_accesa` | pump supply |
| variables | `m_flow`, `Q_gv`, `T_calda`, `T_fredda` | |

Equations: those of the sub-components. Geometry is mirrored with $y\to\text{lato}\cdot y$. The hot-leg drop is
split 1/3 + 2/3 around the junction; the U-tube drop half per leg. `scambioGV=Ideale` with `IdealSG`,
`DittusBoelter` with `SteamGenerator.UTubeSteamGenerator` (explicit wall).

### 4.7 `LoopPrimary` — 2-loop primary circuit (reference)

Vessel: `anelloIngresso` (Volume collecting the cold legs) → `downcomer` (Pipe) → `plenumInf` (Volume) → `nocciolo`
(`Reactor.Core`, §2.10) → `plenumSup` (Volume) → `anello1`, `anello2` (§4.6). Pressurizer (§4.1) on the hot leg of
loop 1 through the `surgeLine` (Pipe, nearly stagnant, `RegimePressione`); spray through `valvolaSpray`
(MSL `ValveIncompressible`, $K_v=30$) from the inlet annulus (pump discharge).

| Kind | Name | Description |
|---|---|---|
| parameters | `dp` (`Data.LoopPrimary`), `dn` (`Reactor.Data.Core`), `n_start`, `z_barre_start`, `portata_min`, `scambioGV`, `pompeRegime`, `w_pompe_start[2]`, `m_flow_start[2]` | |
| inputs | `pompa_accesa[2]`, `z_cmd`, `scram_manuale`, `Q_riscaldatori`, `apertura_spray` (0…1) | |
| connectors | `heatPorts_gv1[2·nGV]`, `heatPorts_gv2[2·nGV]` | SG tubes of the two loops |
| diagnostics | `P_termica`, `Q_gv[2]`, `W_pompe[2]`, `m_flow_anelli[2]`, `p_prz`, `M_totale` | |

`Data.LoopPrimary`: 560 kg/s per loop; drops 30 kPa hot leg, 200 kPa U-tubes, 2×30 kPa cold leg, 50 kPa downcomer
(+ 60 kPa core) against a 400 kPa pump head at 1800 rpm, $J=100$ kg·m² (coast-down about 10 s), $\eta=0.85$;
750 U-tubes of 15 mm, 5 nodes per leg; pressurizer 8 m³, 2 m², level 2 m; surge line D = 0.2 m, 6 m.

### 4.8 `IntegralPrimary` — integral primary circuit (iPWR, main plant)

The whole primary in one vessel without legs. Path: `plenumInf` → `nocciolo` (Core) → `camino` (chimney Pipe, 2
nodes: buoyancy head of natural circulation) → `plenumSup` → `gv[2]` (shell side of the two SG modules, Pipe with
`nGV` nodes, sectors at $y=\pm y_{gv}$, flow downwards) → `aspirazione[2]` (Pipe) → `collettoreAsp[2]` (Volume) →
`pompa[nPompe]` (canned-motor pumps in parallel, `nPompe/2` per sector) with `motore[nPompe]` → `collettoreMand`
(Volume) → `downcomer` (Pipe) → `plenumInf`. The pressurizer sits in the head, connected to the upper plenum by the
holes of a perforated plate (`piastra`, Pipe with relative pressure states) instead of a surge line; spray from the
pump discharge (`valvolaSpray`, $K_v=37$).

| Kind | Name | Description |
|---|---|---|
| parameters | `dp` (`Data.IntegralPrimary`), `dgv` (`SteamGenerator.Data.HelicalSteamGenerator`), `dn`, `n_start`, `z_barre_start`, `portata_min` | |
| parameters | `scambioGV` (`Ideale` with `IdealSG`, `DittusBoelter` with the helical SG), `pompeRegime`, `w_pompe_start[nPompe]`, `m_flow_start`, `pressioneRelativaGV` (default true), `m_flow_small_rel` | |
| replaceable | `pressurizzatore` | `Pressurizer` (default) or `LinearPressurizer`, `constrainedby PressurizerInterface` |
| inputs | `pompa_accesa[nPompe]` (first half sector 1), `z_cmd`, `scram_manuale`, `Q_riscaldatori`, `apertura_spray` | |
| connectors | `heatPorts_gv1[nGV]`, `heatPorts_gv2[nGV]` | shell of SG modules 1 and 2; node 1 at the top (primary inlet) |
| diagnostics | `P_termica`, `Q_gv[2]`, `W_pompe`, `m_flow_gv[2]` (positive downwards), `m_flow_nocciolo`, `w_surge`, `p_prz`, `M_vessel`, `M_totale` | |

When coupled to `HelicalSteamGenerator`, shell node $i$ is connected to module wall node $nGV+1-i$
(counter-flow).

`Data.IntegralPrimary`: 15.5 MPa, 280/310 °C, 1120 kg/s; 4 pumps (SMART), head 150 kPa at 3600 rpm,
$J=1.5$ kg·m² (coast-down about 3 s), $\eta=0.75$, slip 0.02; drops 60 (core) + 10 (chimney) + 50 (SG bundle) + 10
(suction) + 20 (downcomer) = 150 kPa; chimney top at $z=8.5$ m, SG bundle from 8 to 0 m at $y=\pm1.2$ m, pumps at
$-0.6$ m; pressurizer 14 m³, 7 m², level 1 m; 20 shell nodes per sector. For the ideal sink,
$UA_{gv}=\frac{90\ \text{MW}}{T_h-T_c}\,N\Bigl[\bigl(\tfrac{T_h-T_s}{T_c-T_s}\bigr)^{1/N}-1\Bigr]$ (exact for $N$ mixed
volumes in series).

**Examples and tests:** `Primary.Examples`: `TestPressurizer`, `LoopPrimarySteadyState`, `…NaturalCirculation`,
`…Rolling`, `…CoastDown`, `…PumpLoss`, `IntegralPrimarySteadyState`, `…NaturalCirculation`, `…Rolling`,
`…Transients` (`test_pressurizer.py`, `test_loop_primary.py`, `test_integral_primary.py`).

---

## 5. SteamGenerator

Package `SeaCore.SteamGenerator`: the once-through helical-tube SG module of the iPWR (finite-volume and
quasi-static versions behind a common interface), the recirculating U-tube SG of the reference, and the passive
residual heat removal system (PRHRS).

### 5.1 `Interfaces.OnceThroughModule` (partial)

Common interface of the two once-through modules, so that ship and benches choose the model with a `replaceable`.

| Kind | Name | Description |
|---|---|---|
| package | `Medium` | secondary medium |
| parameters | `d` (`Data.HelicalSteamGenerator`), `n` (20 wall nodes), `r_ingresso[3]` (feedwater inlet, bottom), `r_uscita[3]` (default `r_ingresso + {0,0,d.H}`) | |
| initialization | `p_start`, `T_start`, `T_parete_start`, `T_parete_start_nodi[n]`, `h_start_tubi[n]` (e.g. `d.h_tubi_regime`) | |
| connectors | `heatPorts_primario[n]` (HeatPort_a, wall face towards the primary; node $i$ from the bottom up), `port_alimento` (bottom), `port_vapore` (top) | |
| outputs (variables) | `Q_primario`, `Q_secondario`, `p_vapore`, `T_vapore`, `surriscaldamento`, `x_uscita`, `M_secondario`, `U_secondario`, `m_vapore_uscita`, `h_vapore_uscita` | |

### 5.2 `HelicalSteamGenerator` — finite-volume once-through module

The $N_\text{tubi}$ helical tubes are one `Pipe` (`tubi`, §3.1) with the total cross section, between `r_ingresso`
and `r_uscita` (path length $L_\text{tubo}$), `attrito=Darcy` (Friedel × Ito, or Colombo), `scambio=Bifase` (Chen,
dryout at `d.x_dryout`, Groeneveld), coil diameter `d.D_spira`; and one `PlaneWall` (`parete`, §3.4) of Inconel
690. Extra parameters: `regimeIniziale` (default false: start values, steady state reached in a few minutes),
`pareteRegimeIniziale`.

Connections: `heatPorts_primario` → wall face a; wall face b → tube nodes; ports to the tube ends. Outputs:
$$T_\text{vapore}=T_n,\quad \text{surriscaldamento}=T_n-T_\text{sat}(p_n),\quad x_\text{uscita}=x_n,\quad
\dot m_\text{uscita}=\dot m_{n+1},\quad Q_\text{secondario}=\textstyle\sum_i\dot Q_i$$
No level and no dome: the feedwater flow directly sets steam production and superheat. The primary (shell) side
belongs to `Primary.IntegralPrimary` and is connected in counter-flow (primary enters at the top, node $n$).

`Data.HelicalSteamGenerator` (90 MW per module, from IRIS and SMART): 5.5 MPa, feedwater 141.7 °C, 39.6 kg/s;
420 tubes, $D_i=13.2$ mm, wall 2.1 mm, $L=52$ m, coil diameter 1.1 m, bundle height 8 m, $x_\text{dryout}=0.85$;
Inconel 690 ($\lambda=16$, $\rho=8190$, $c=450$); shell side $A=0.5$ m², $D_h=25$ mm, $\Delta p=50$ kPa;
steady-state profiles `h_tubi_regime[20]`, `T_parete_regime[20]` (from `scripts/profilo_regime_gv.py`).

### 5.3 `HelicalSteamGeneratorQS` — quasi-static once-through module

Same interface; the secondary has **no states** (simplification G1). The wall (`PlaneWall`, $n$ nodes) stays
dynamic and carries the thermal storage. At every instant the enthalpy profile is obtained by an explicit march from
the bottom over $N=nm$ sub-nodes (`m` sub-nodes per wall node, default 4), with the same correlations as `Pipe`.

| Kind | Name | Description |
|---|---|---|
| parameters | `m` (4), `usaRitardo` (true), `m_flow_small`, `dx_dryout`, `n_Pr`, `tau_min` (1 s), `dT_reg` (0.1 K) | |
| parameters | `dp_profilo_nom` (3.67 bar, total secondary loss at the nominal flow, G-07), `dp_gravita_nom` (0) | |
| outer | `nave` | for the diagnostic gravity term |
| state | `h_uscita` (with `usaRitardo`) | delayed outlet enthalpy |
| diagnostics | `h[N+1]`, `x[N]`, `T_f[N]`, `q[N]`, `Q_sub[N]`, `Q_eff[N]`, `dp_attrito[N]`, `dp_gravita[N]`, `M_tubi`, `tau` | |

**Equations.** Mass: $\dot m_\text{out}=\dot m_\text{in}=\dot m$, $\dot m_r=\sqrt{\dot m^2+\epsilon^2}$. Pressure (estimated,
not marched, to avoid algebraic loops):
$$p_\text{in}=p_\text{out}+\Delta p_\text{est},\qquad \Delta p_\text{est}=\Delta p_\text{profilo,nom}\frac{\mathrm{regSquare}(\dot m,\epsilon)}{\dot m_\text{nom}^2},\qquad
p_j=p_\text{out}+\Delta p_\text{est}\Bigl(1-\frac{j-1/2}{N}\Bigr)$$
Saturation and transport properties at the mean pressure; saturation enthalpies interpolated linearly along the tube.
Heat flux of sub-node $j$ (in wall node $i=\lceil j/m\rceil$), with half the wall thickness in series
($R_{1/2}=s/(2\lambda)$):
$$q''_\text{grezzo}=\texttt{wallHeatFlux}(T_{w,i},T_{f,j},\dots),\qquad
\alpha_\text{eff}=\frac{\max\bigl(q''_\text{grezzo}\Delta T,0\bigr)}{\Delta T^2+\Delta T_\text{reg}^2},\qquad
q''_j=\frac{\alpha_\text{eff}}{1+R_{1/2}\alpha_\text{eff}}\,\Delta T,\quad \Delta T=T_{w,i}-T_{f,j}$$
Heat of the sub-node with the exact isothermal-wall solution ($P$ wetted perimeter, $\delta L=L/N$):
$$\mathrm{NTU}_j=\frac{\alpha_\text{eff}}{1+R_{1/2}\alpha_\text{eff}}\frac{P\,\delta L}{\dot m_r}\frac{dT}{dh},\qquad
Q_{\text{sub},j}=q''_jP\,\delta L\,\frac{1-e^{-\mathrm{NTU}_j}}{\mathrm{NTU}_j}$$
($dT/dh=1/c_p$ in single phase, 0 in two phase, blended within ±0.01 of quality.) Energy march with a soft limit at the
enthalpy $h_{w,j}$ of the fluid at the wall temperature ($\Delta h_{\lim}=h_{w,j}-h_j$):
$$h_{j+1}=h_j+\begin{cases}\dfrac{(Q_\text{sub}/\dot m_r)\,|\Delta h_{\lim}|}{\bigl[(Q_\text{sub}/\dot m_r)^4+\Delta h_{\lim}^4+1\bigr]^{1/4}} & Q_\text{sub}\Delta h_{\lim}>0\\ 0&\text{otherwise}\end{cases},\qquad h_1=h_\text{in}$$
The heat actually received $Q_{\text{eff},j}=\dot m_r(h_{j+1}-h_j)$ is withdrawn from the wall node. Outlet with the
renewal time of the tubes ($\approx18$ s at nominal):
$$\frac{dh_\text{uscita}}{dt}=\frac{h_{N+1}-h_\text{uscita}}{\tau},\qquad \tau=\max\Bigl(\frac{M_\text{tubi}}{\dot m_r},\tau_\text{min}\Bigr),\qquad
M_\text{tubi}=A\,\delta L\sum_j\rho_j$$
Lost with respect to 5.2: the mass and energy storage of the fluid and the natural circulation of the PRHRS
(A-SG-12). Convergence of both modules: G-12, G-15 (`test_helical_steam_generator.py`, `test_sg_storage.py`).

### 5.4 `UTubeSteamGenerator` — recirculating U-tube SG (reference)

`PlaneWall` (`parete`, U-tubes) + `Components.SecondarySide` (`secondario`, Åström–Bell).

| Kind | Name | Description |
|---|---|---|
| parameters | `d` (`Data.UTubeSteamGenerator`), `n` (10), `r[3]` (bundle centre), `regimeIniziale`, `T_parete_start`, `livello_start`, `p_start` | |
| connectors | `heatPorts_primario[n]`, `port_alimento`, `port_vapore` | |
| variables | `Q_primario`, `Q_secondario`, `p_vapore`, `livello` | |

`Data.UTubeSteamGenerator`: 90 MW, 5.5 MPa, 42 kg/s, feedwater 140 °C; 750 tubes of 15 mm, wall 1 mm, 14 m;
riser 4 m³, downcomer 2 m³ (0.25 m²), dome 10 m³ (3 m²), level 1.5 m; $k_\text{circolazione}=292$ (circulation
ratio 4), $V_{sd0}=7.7$ m³, $T_d=12$ s, $\beta=0.3$, shell metal $C=2\cdot10^7$ J/K.

### 5.5 `Components.SecondarySide` — Åström–Bell drum model

States: pressure $p$, total water volume $V_{wt}$, riser outlet quality $x$, steam volume below the free surface
$V_{sd}$. Saturated liquid and steam; quality linear along the riser.

| Kind | Name | Description |
|---|---|---|
| parameters | `d`, `n`, `r[3]`, `h_conv` (1000 W/m²K), `regimeIniziale`, `p_start`, `livello_start`, `x_start` | |
| outer | `nave` | gravity along the SG axis |
| connectors | `port_alimento`, `port_vapore` (saturated steam), `heatPorts[n]` (outer face of the tubes) | |
| variables | `livello`, `q_dc` (recirculation), `q_r`, `alfa_v`, `Q`, `rapportoCircolazione`, `M_tot`, `E_tot` | |

**Heat transfer** (Thom nucleate boiling + small linear term, per port, $A_i=A_\text{esterna}/n$):
$$\dot Q_i=A_i\left[h_\text{conv}(T_{w,i}-T_\text{sat})+\frac{(T_{w,i}-T_\text{sat})\,|T_{w,i}-T_\text{sat}|}{\bigl(0.022\,e^{-p/8.7\,\text{MPa}}\bigr)^2}\right]$$
**Balances** (Åström and Bell 2000; $\rho_w,\rho_s,h_w,h_s$ saturation properties, $h_c=h_s-h_w$, $V_t$ total volume,
$V_{st}=V_t-V_{wt}$):
$$(\rho_w-\rho_s)\dot V_{wt}+\Bigl(V_{st}\frac{\partial\rho_s}{\partial p}+V_{wt}\frac{\partial\rho_w}{\partial p}\Bigr)\dot p=q_f-q_s$$
$$(\rho_wh_w-\rho_sh_s)\dot V_{wt}+\Bigl[V_{st}\Bigl(h_s\frac{\partial\rho_s}{\partial p}+\rho_s\frac{\partial h_s}{\partial p}\Bigr)+V_{wt}\Bigl(h_w\frac{\partial\rho_w}{\partial p}+\rho_w\frac{\partial h_w}{\partial p}\Bigr)-V_t+C_m\frac{dT_s}{dp}\Bigr]\dot p=Q+q_fh_f-q_sh_s$$
Riser (combined mass and energy, gives $\dot x$), with $\dot M_r=V_r\bigl[(\bar\alpha\partial_p\rho_s+(1-\bar\alpha)\partial_p\rho_w)\dot p+(\rho_s-\rho_w)\dot{\bar\alpha}\bigr]$:
$$V_r\Bigl[\bigl(\bar\alpha\,\partial_p(\rho_sh_s)+(1-\bar\alpha)\partial_p(\rho_wh_w)-1\bigr)\dot p+(\rho_sh_s-\rho_wh_w)\dot{\bar\alpha}\Bigr]-(h_w+xh_c)\dot M_r=Q-xh_cq_{dc}$$
Steam below the free surface (residence time $T_d$, produces *shrink & swell*):
$$\rho_s\dot V_{sd}+V_{sd}\partial_p\rho_s\,\dot p+\frac{\rho_sV_{sd}\partial_ph_s+\rho_wV_{wd}\partial_ph_w-V_{sd}-V_{wd}}{h_c}\dot p+x(1+\beta)\dot M_r
=\frac{\rho_s}{T_d}(V^\text{eff}_{sd0}-V_{sd})+\frac{h_f-h_w}{h_c}q_f\,\phi_\text{cond}$$
with $V^\text{eff}_{sd0}=V_{sd0}\,\max(xq_{dc},0)/q_\text{vapore,riser,nom}$ (no bubbles at zero power) and
$\phi_\text{cond}$ switching off the feedwater condensation when $V_{sd}\to0$.
Recirculation (quasi-static momentum, $g$ along the ship $z$ axis from $\mathbf g_\text{eff}(\mathbf r)$):
$$q_{dc}=\sqrt{\frac{2\rho_wA_{dc}(\rho_w-\rho_s)\,g\,\bar\alpha^+V_r}{k}},\qquad q_r=q_{dc}-\dot M_r$$
Level: $V_{wd}=V_{wt}-V_{dc}-(1-\bar\alpha)V_r$, $\text{livello}=(V_{wd}+V_{sd})/A_\text{duomo}$. Ports at pressure $p$,
steam at $h_s$.

### 5.6 `Components.meanVoidFraction` (function)

Mean void fraction in a riser with quality growing linearly from 0 to $x$ (no slip), and $\partial\bar\alpha/\partial x$:
$$\bar\alpha=\frac{\rho_w}{\rho_w-\rho_s}\Bigl[1-\frac{\ln(1+a)}{a}\Bigr],\qquad a=\frac{(\rho_w-\rho_s)x}{\rho_s}$$
(series expansion for $|a|<10^{-4}$). $\partial\bar\alpha/\partial p$ is computed by central differences in
`SecondarySide`.

### 5.7 `PRHRS` — passive residual heat removal train (SMART type)

One train per SG module: on the scram signal, after `d.t_ritardo`, the isolation valve on the condensate return
opens (main steam and feedwater are isolated by the plant), and the SG secondary becomes a closed natural-circulation
loop: steam rises in `lineaVapore` to the condensing exchanger `scambiatore` immersed in a tank, the condensate
descends in `lineaRitorno` to the SG feedwater inlet.

| Kind | Name | Description |
|---|---|---|
| parameters | `d` (`Data.PRHRS`), `r_vapore[3]`, `r_ritorno[3]`, `nNodi_hx` (6), `p_start` | |
| input | `attivo` (Boolean) | PRHRS signal (scram) |
| outputs | `aperto` (Boolean), `M_circuito` [kg] | valves open (isolate steam and feedwater); water in the circuit |
| connectors | `port_vapore` (from the SG outlet), `port_ritorno` (to the SG inlet) | |
| variables | `Q_vasca`, `m_flow`, `M` | |

Components: three `Pipe`s (stagnant in normal service: relative pressures, `RegimePressione`, regularisation at
0.1 of the design flow); the exchanger has `scambio=Costante` ($\alpha_\text{interno}$); `valvola` (MSL
`ValveLinear`) with stroke $\dot y=(u-y)/T_\text{valvole}$, $u\in\{0,1\}$; tank = heat capacitor
$C=V_\text{vasca}\cdot995\cdot4180$ J/K connected through conductances $\alpha_\text{esterno}A_\text{scambio}/n$. Logic:
$t_\text{segnale}$ at the rising edge of `attivo`; valves open (latched) when $t\ge t_\text{segnale}+t_\text{ritardo}$.
Driving head: condensate column from the exchanger outlet to the SG inlet minus the steam and mixture columns.

`Data.PRHRS`: 2 % of 180 MW per train (3.6 MW), delay 5 s, valve time 2 s; exchanger 40 tubes of 21 mm, 4 m, between
$z=18$ and 14 m; $\alpha_\text{int}=10^4$, $\alpha_\text{est}=2000$ W/m²K; tank 100 m³ at 40 °C; design flow 1.5 kg/s.
Simplifications (A-SG-09): tank without boiling, no make-up tank.

### 5.8 `EquivalentPRHRS` — PRHRS as a heat sink on the primary

Used with the quasi-static SG, which cannot represent natural circulation in the tubes. After the scram and the
delay, heat goes from each primary node of the SG to the sea:
$$\dot Q_i=y(t)\,\frac{G}{n}\,(T_i-T_\text{mare}),\qquad G=\frac{Q_\text{nom}}{T_\text{progetto}-T_\text{mare}},\qquad \dot y=\frac{u-y}{T_\text{valvole}}$$
($T_\text{progetto}=280$ °C, $T_\text{mare}=25$ °C). Connectors: `ports[n]` (HeatPort_a), input `attivo`, outputs `aperto`
(from the previous event iteration, to break an algebraic loop at initialization), `M_circuito` (= 0). Lost: the flow
of the circuit and the isolated secondary pressure (A-SG-13).

**Examples and tests:** `SteamGenerator.Examples`: `TestHelicalSteamGenerator` (and N10…N160, QS, QSN40/80, Valve,
ValveN80, ValveQS), `IntegralPrimaryWithSG` (primary with the 2 modules), `TestUTubeSteamGenerator`,
`LoopPrimaryWithSG`, `LoopPrimarySteamFlowControl` (and the Savannah variants, V-22), `TestPRHRS`
(`test_helical_steam_generator.py`, `test_sg_storage.py`, `test_utube_steam_generator.py`, `test_prhrs.py`,
`test_savannah.py`).

---

## 6. Secondary

Package `SeaCore.Secondary`: Rankine cycle of one turbogenerator (TG), half of the plant. Valves are MSL
(`ValveCompressible` for steam, `ValveIncompressible` for water, $K_v$ sizing).

### 6.1 `Components.StodolaTurbine` — turbine section

| Kind | Name | Description |
|---|---|---|
| nominal point | `m_flow_nom`, `p_in_nom`, `p_out_nom`, `d_in_nom` | defines the Stodola constant |
| parameters | `eta_secco` (0.87), `a_Baumann` (1), `w_small` (1 rad/s) | dry isentropic efficiency, wetness correction, torque regularisation |
| connectors | `port_a` (admission), `port_b` (exhaust), `flange` (Flange_b, towards the generator) | |
| variables | `m_flow`, `p_in`, `p_out`, `h_in`, `h_is`, `h_out`, `x_out`, `y_in`, `y_is`, `eta`, `W`, `w` | |

**Equations.** Stodola ellipse (critical flow for $p_\text{out}\to0$), regularised at zero $\Delta p$:
$$\dot m=K_t\sqrt{\frac{\rho_\text{in}}{p_\text{in}}}\ \mathrm{regRoot}\bigl(p_\text{in}^2-p_\text{out}^2\bigr),\qquad
K_t=\frac{\dot m_\text{nom}}{\sqrt{p_\text{in,nom}\rho_\text{in,nom}\bigl(1-(p_\text{out,nom}/p_\text{in,nom})^2\bigr)}}$$
Expansion with Baumann's wetness correction ($y$ = wetness, 0 for superheated steam, mean of admission and isentropic
exhaust):
$$h_\text{is}=h(p_\text{out},s_\text{in}),\qquad \eta=\eta_\text{secco}\Bigl(1-a\,\frac{y_\text{in}+y_\text{is}}{2}\Bigr),\qquad
h_\text{out}=h_\text{in}-\eta(h_\text{in}-h_\text{is})$$
$$W=\dot m(h_\text{in}-h_\text{out}),\qquad \tau_\text{flange}=-\frac{W\,\omega}{\omega^2+\omega_\text{small}^2}$$
No storage (a volume goes between two sections); reverse flow not foreseen.

### 6.2 `Components.TwoPhaseTank` — equilibrium two-phase tank

Perfectly mixed volume in liquid–vapour equilibrium (states $p$, $h$ of the mixture): condenser, deaerator, moisture
separator, feedwater-heater shell.

| Kind | Name | Description |
|---|---|---|
| parameters | `nPorts`, `nVapore`, `V`, `A`, `m_flow_small` | inlets (mixture), vapour outlets, volume, cross section |
| steam trap | `scaricatore`, `livello_scaricatore`, `k_scaricatore` | liquid leaves through an ideal trap |
| initialization | `regimeIniziale`, `p_start`, `livello_start` | at steady state the level must be imposed |
| connectors | `ports[nPorts]`, `port_liquido` (bottom), `ports_vapore[nVapore]` (top), `heatPort` (at saturation) | |
| variables | `medium`, `x`, `V_l`, `livello`, `M`, `U`, `mb_flow`, `Hb_flow` | |

**Equations:**
$$\frac{dM}{dt}=\sum\dot m,\qquad \frac{dU}{dt}=\sum\dot m\,h_\text{upwind}+\dot Q,\qquad M=V\rho,\ U=Mu$$
$$x=\mathrm{clip}_{[0,1]}\frac{h-h_l}{h_v-h_l},\qquad V_l=\frac{M(1-x)}{\rho_l},\qquad \text{livello}=V_l/A$$
Liquid leaves at $\min(h,h_l)$, vapour at $\max(h,h_v)$; all ports at pressure $p$ except the trapped liquid port:
$$\dot m_\text{liquido}=-k_\text{scaricatore}\,(\text{livello}-\text{livello}_\text{scaricatore})^+$$
(free downstream pressure). No hydrostatic head.

### 6.3 `Components.SeawaterCooling` — condenser cooling

Sea water through the condenser tubes, condensing side at uniform temperature (ε-NTU):
$$\dot Q=\dot m_\text{mare}c_p\,(T_\text{cond}-T_\text{mare})\bigl(1-e^{-\mathrm{NTU}}\bigr),\qquad \mathrm{NTU}=\frac{UA}{\dot m_\text{mare}c_p},\qquad
T_\text{uscita}=T_\text{mare}+\frac{\dot Q}{\dot m_\text{mare}c_p}$$
Parameters `UA`, `cp` (4000); connector `port` (HeatPort_a, to the condenser `heatPort`); inputs `m_flow`, `T_mare`.

### 6.4 `Components.TurbineLine` — steam line of one TG

Admission valve `valvola` → steam chest `cassa` (Volume) → HP section `ap` → moisture separator `separatore`
(TwoPhaseTank with trap; dry steam to the LP and to the feedwater heater through `spillamentoPre`, orifice with check
valve) → first LP section `bp1` → `crossover` (Volume, extraction to the deaerator `spillamentoDea`) → second LP
section `bp2` → `condensatore` (TwoPhaseTank) cooled by `mare` (SeawaterCooling). Steam bypass `bypass` from the
steam header to the condenser. The three sections drive the same `flange`.

| Kind | Name | Description |
|---|---|---|
| parameter | `ds` (`Data.Secondary` or `Data.SecondaryIPWR`) | cycle data |
| connectors | `port_vapore` (from the SGs), `port_condensa` (hotwell), `port_drenaggio` (separator drain), `port_spillamento_pre`, `port_spillamento_dea`, `flange` | |
| inputs | `apertura` (admission valve), `apertura_bypass`, `m_mare`, `T_mare` | |
| variables | `W` (mechanical power $=W_{AP}+W_{BP1}+W_{BP2}$), `m_vapore`, `m_bypass` | |

### 6.5 `Components.FeedwaterSystem` — condensate and feedwater train

Hotwell → `pompaCondensa` (Pump + SimpleInductionMotor, always on) → `valvolaCondensa` (deaerator level) →
`degasatore` (TwoPhaseTank: condensate, LP extraction, separator drain, heater drain, recirculation) →
`pompaAlimento` → heater tubes `tubiPreriscaldatore` (Pipe, 5 nodes, `Costante`, shell `mantello` = TwoPhaseTank
with trap heated by the HP-exhaust steam) → `valvolaAlimento` → SGs. Minimum-flow recirculation `ricircolo`
(about 2 kg/s) back to the deaerator.

| Kind | Name | Description |
|---|---|---|
| parameters | `ds`, `k_livello` (2 1/m), `apertura0_condensa` (0.47), `k_portata` (1), `Ti_portata` (5 s) | |
| connectors | `port_condensa`, `ports_drenaggi[1]`, `port_spillamento_dea`, `port_spillamento_pre`, `port_alimento` | |
| input | `portata_richiesta` [kg/s] | requested feedwater flow |
| variable | `W_pompe` | pump power to the fluid |

**Local controls:**
$$a_\text{condensa}=\mathrm{clip}_{[0.02,1]}\Bigl(a_0-k_\text{livello}(\ell_\text{dea}-\ell_\text{dea,nom})\Bigr)$$
feedwater valve opening from a PI (MSL `LimPID`, limits 0…1, initialised at steady state) on
$\dot m_\text{richiesta}/\dot m_\text{nom}$ against $\dot m_\text{misurata}/\dot m_\text{nom}$.

`Data.Secondary` (reference, saturated steam): 42 kg/s per TG, 5.47 MPa at the SGs, 5.3 MPa in the chest, HP
exhaust 0.5 MPa, LP extraction 0.2 MPa, condenser 7 kPa; section flows 42 / 34.2 / 29.9 kg/s; $\eta=0.87$;
condenser $UA=6.6$ MW/K, sea 1950 kg/s at 25 °C; bypass $K_v=105$ (40 %). `Data.SecondaryIPWR` extends it:
5.5 MPa, design superheat 25 K, 39.6 / 33.0 / 28.9 kg/s, bypass $K_v=158$ (60 %).

**Examples and tests:** `Secondary.Examples`: `TestTurbine`, `TestTurbineLine`, `TestCondenser`,
`TestFeedwaterSystem`, `SteamCycle` (`test_turbine.py`, `test_condenser.py`, `test_steam_cycle.py`).

---

## 7. Electrical

Package `SeaCore.Electrical`: active-power balance model of the on-board grid (decision of 2026-09-25). The main
switchboard is an **equivalent bus** built with `Modelica.Electrical.Analog` pins: active power is $P=v\,i$ and the
voltage is proportional to the speed of the turbogenerators, $v=k_\text{EMF}\,\omega$, hence to the frequency.
Generators are ideal electromechanical converters with a loss resistance, so generators in parallel stay
synchronised. Voltage regulation, reactive power and electromagnetic transients are not represented. All loads use the
regularisation $i=P\,v/(v^2+v_\text{small}^2)$, $v_\text{small}=100$ V, so they behave when the bus is dead.

`Data.Grid`: $V_\text{nom}=6600$ V, $f_\text{nom}=60$ Hz, $\omega_{TG}=2\pi f_\text{nom}$ (2 poles, 3600 rpm),
$P_{TG}=55$ MW, $\eta_\text{gen}=0.975$, $J_{TG}=1500$ kg·m² ($H\approx1.9$ s), droop 4 %;
$k_\text{EMF}=V_\text{nom}/\omega_{TG}$, $R_\text{gen}=(1-\eta)V_\text{nom}^2/P_{TG}$.

### 7.1 `Components.Generator` — turbogenerator

MSL `RotationalEMF` ($v=k\omega$, $\tau=k\,i$) in series with a `Resistor` $R_\text{gen}$.

| Kind | Name | Description |
|---|---|---|
| parameter | `dr` (`Data.Grid`) | |
| connectors | `flange` (Flange_a, from the turbine), `p`, `n` (switchboard) | |
| variables | `P_meccanica`, `P_elettrica`, `f` | $f=\omega/2\pi$ (2 poles) |

$$P_\text{meccanica}=P_\text{elettrica}+R\,i^2,\qquad v_\text{emf}=k_\text{EMF}\,\omega$$
The rotor inertia is a separate `Rotational.Components.Inertia` on the shaft (in the plant: turbine + generator,
`J_TG`). The swing equation of the TG is therefore $J_{TG}\dot\omega=\tau_\text{turbina}-k_\text{EMF}\,i$.

### 7.2 `Components.PowerLoad` — constant-power load

| Kind | Name | Description |
|---|---|---|
| parameters | `use_P_in`, `P` | fixed power or from the connector |
| connectors / input | `p`, `n`; `P_in` (conditional) | |
| variable | `P_assorbita` | |

$$i=\frac{P\,v}{v^2+v_\text{small}^2}$$

### 7.3 `Components.InductionMotor` — induction motor on the switchboard

Like `Primary.Components.SimpleInductionMotor` (§4.4) but the synchronous speed follows the bus frequency and the
power is drawn from the bus.

| Kind | Name | Description |
|---|---|---|
| parameters | `dr`, `w_nom`, `tau_nom`, `s_nom` | |
| connectors / input | `p`, `n`, `flange` (Flange_b), `acceso` | |
| variables | `w_sinc`, `w`, `tau`, `P_el` | |

$$\omega_\text{sinc}=\omega_\text{sinc,nom}\,\frac{v}{V_\text{nom}},\qquad \tau=k(\omega_\text{sinc}-\omega)\ \text{(if on)},\qquad
P_\text{el}=\tau\,\omega_\text{sinc},\qquad i=\frac{P_\text{el}\,v}{v^2+100^2}$$
(rotor losses included; iron and stator losses not).

### 7.4 `Components.EmergencyDiesel` — emergency diesel generator

`Generator` + rotor `Inertia` ($J$) + engine torque source, connected to the bus through an `IdealClosingSwitch`.

| Kind | Name | Description |
|---|---|---|
| parameters | `dr`, `P_max` (8 MW), `J` (300), `statismo` (0.04), `T_motore` (3 s), `ritardo` (10 s), `Ti` (20 s), `inParallelo` | |
| connectors / input | `p`, `n`; `avvio` (Boolean, latched) | |
| states | `P_motore`, `x` (governor integral), rotor speed | |

Breaker closed when `inParallelo` or $t\ge t_\text{avvio}+\text{ritardo}$. Governor (droop + slow integral) and
first-order engine:
$$\dot x=\frac{\omega_{TG}-\omega}{\omega_{TG}\,T_i}\ \text{(when connected, not in parallel)},\qquad
T_\text{motore}\dot P_\text{motore}=\mathrm{clip}_{[0,P_\text{max}]}\Bigl[P_\text{max}\Bigl(\frac{\omega_{TG}-\omega}{s\,\omega_{TG}}+x\Bigr)\Bigr]-P_\text{motore}$$
$\tau_\text{motore}=P_\text{motore}/\max(\omega,1)$. With `inParallelo=true` it delivers nothing at 60 Hz and takes the
load by droop when the frequency falls.

### 7.5 `Components.Battery` — battery energy storage on the switchboard

Cells + bidirectional converter + transformer, quasi-stationary (optional, 30 MW / 10 MWh).

| Kind | Name | Description |
|---|---|---|
| parameters | `dr`, `P_max` (30 MW), `E_nom` (10 MWh), `SOC_start` (0.5), `SOC_min` (0.1), `SOC_max` (0.9), `dSOC` (0.05), `eta` (0.95 per direction) | |
| connectors | `p`, `n` | switchboard |
| input | `P_rif` [W] | requested power (positive in discharge) |
| outputs | `P_rete` [W], `SOC` | power to the switchboard; state of charge (state) |
| variables | `P_celle`, `E` | |

**Equations.** Command clipped by the converter rating and reduced linearly to zero within `dSOC` of the SOC limits:
$$P_\text{rete}=\min\Bigl(P_\text{max}\,\mathrm{clip}_{[0,1]}\tfrac{SOC-SOC_\text{min}}{\delta},\ \max\bigl(-P_\text{max}\,\mathrm{clip}_{[0,1]}\tfrac{SOC_\text{max}-SOC}{\delta},\ P_\text{rif}\bigr)\Bigr)$$
$$P_\text{celle}=\begin{cases}P_\text{rete}/\eta&P_\text{rete}>0\\P_\text{rete}\,\eta&\text{otherwise}\end{cases},\qquad
E_\text{nom}\frac{dSOC}{dt}=-P_\text{celle},\qquad i_p=-\frac{P_\text{rete}\,v}{v^2+v_\text{small}^2}$$
(round-trip efficiency $\eta^2$, A-EL-05). No cell voltage, internal resistance, temperature or ageing: an energy
integrator for transients of minutes. The command comes from `Controls.BatteryManagement` (§9.10).

**Examples and tests:** `Electrical.Examples`: `TestGrid` (droop, swing equation, load sharing; `test_grid.py`),
`TestBattery` (`test_battery.py`).

---

## 8. Propulsion

Package `SeaCore.Propulsion`: turbo-electric propulsion with fixed-pitch propellers (astern by reversing the motor)
and one degree of freedom of the ship (surge).

**Data records.** `Data.NavalShip` (naval ship, 2 shafts): 22 000 t, added mass 5 %, $L=200$ m, design speed 25 kn,
$k_R=14\,090$ N·s²/m², wake 0.10, thrust deduction 0.12, propeller $D=5.5$ m, $P/D=1.2$, $A_E/A_0=0.8$, $Z=5$,
reverse-rotation factors $\alpha_T=0.65$, $\alpha_Q=0.75$, 150 rpm, 22.9 MW per shaft, motor 25 MW, $\tau_\text{max}=1.2\tau_\text{nom}$,
$J_\text{asse}=5\cdot10^4$ kg·m², $\eta_\text{motore}=0.95$, hotel 6 MW. `Data.ContainerShip` (ship of the papers, KCS
scaled by Froude similarity) extends it: **1 shaft with 2 motors in tandem**, 272.9 m, 89 070 t,
25.47 kn ($v=13.105$ m/s), $k_R=14\,414$, wake 0.2216, thrust deduction 0.2160, $D=9.373$ m, $P/D=0.9825$, 91.4 rpm,
49.1 MW on the shaft, 2 × 27 MW motors, $J=7.2\cdot10^5$ kg·m², hotel 2.5 MW, switchboard braking resistor 10 MW
(between 61 and 63 Hz). $\tau_\text{nom}=P_\text{asse}/(n_\text{motori/asse}\,\omega_\text{nom})$.

### 8.1 `Components.bSeriesCoefficients` (function)

Wageningen B-series regression (Oosterveld and van Oossanen 1975, $\mathrm{Re}=2\cdot10^6$): inputs $J$, $P/D$,
$A_E/A_0$, $Z$; outputs $K_T$, $K_Q$ and their derivatives with respect to $J$.
$$K_T=\sum_{k=1}^{39}C^T_k\,J^{s_k}(P/D)^{t_k}(A_E/A_0)^{u_k}Z^{v_k},\qquad K_Q=\sum_{k=1}^{47}C^Q_k\,J^{s_k}(P/D)^{t_k}(A_E/A_0)^{u_k}Z^{v_k}$$
Checked on B4-70, $P/D=1$: $K_T(0)=0.455$, $10K_Q(0)=0.675$, $\eta_{0,\max}=0.69$ at $J\approx0.85$.

### 8.2 `Components.propeller4Q` (function) — simplified four-quadrant propeller

Inputs $n$ [rev/s] (negative = reverse rotation), $V_a$, $\rho$, $D$, $P/D$, $A_E/A_0$, $Z$, `J_lim` (1.0),
`alfaT`, `alfaQ`; outputs thrust $T$ (positive ahead) and torque $Q$ (positive opposing positive rotation).
With $V_r=V_a\,\mathrm{sign}(n)$ and $|n|$, written without dividing by $n$ (so $T,Q\to0$ continuously for $n\to0$):
$$F_T=\begin{cases}K_T(0)|n|^2+K_T'(0)\,V_r|n|/D & V_r<0\\[2pt]
\bigl(K_T(J_l)-K_T'(J_l)J_l\bigr)|n|^2+K_T'(J_l)\,V_r|n|/D & V_r\ge J_l|n|D\\[2pt]
K_T\bigl(V_r/(|n|D)\bigr)|n|^2&\text{otherwise}\end{cases}$$
(same for $F_Q$), then
$$T=\rho D^4F_T\cdot\begin{cases}1&n\ge0\\-\alpha_T&n<0\end{cases},\qquad Q=\rho D^5F_Q\cdot\begin{cases}1&n\ge0\\-\alpha_Q&n<0\end{cases}$$
Simplification of the four-quadrant data of Van Lammeren (1969).

### 8.3 `Components.Propeller`

| Kind | Name | Description |
|---|---|---|
| parameters | `dn` (`Data.NavalShip`/`ContainerShip`), `rho` (1025) | |
| connectors | `asse` (Rotational Flange_a, from the motor), `scafo` (Translational Flange_b, thrust bearing) | |
| variables | `w`, `n`, `v`, `Va`, `T`, `Q`, `J` (diagnostic), `P_asse`, `P_spinta` | |

$$V_a=(1-w_s)\,v,\qquad (T,Q)=\texttt{propeller4Q}(n,V_a,\dots),\qquad \tau_\text{asse}=Q,\qquad F_\text{scafo}=-(1-t)\,T$$

### 8.4 `Components.Hull`

Translational mass with added mass and quadratic resistance.

| Kind | Name | Description |
|---|---|---|
| parameters | `dn`, `v_start` | |
| connector | `flange` (Translational Flange_a, thrust bearing) | |
| variables | `v`, `v_nodi` (knots), `s` (distance), `R` | |

$$m_\text{nave}(1+m_a)\frac{dv}{dt}=\sum F_\text{thrust}-R,\qquad R=k_R\,v|v|$$

### 8.5 `Components.PropulsionMotor` — electric propulsion motor with converter

| Kind | Name | Description |
|---|---|---|
| parameters | `dn`, `dr`, `Kp` (default $10J_\text{asse}/n_\text{motori/asse}$), `Ti` (2 s), `regimeIniziale`, `P_rigenerazione_max` (0) | |
| options | `use_tau_rif` (torque follower: second motor in tandem), `use_limite` (power-management limit) | |
| connectors | `p`, `n` (switchboard), `asse` (Flange_b, towards the propeller) | |
| inputs | `w_rif` [rad/s] (negative astern), `limite` (0…1, conditional), `tau_rif` [N·m] (conditional) | |
| output | `tau_richiesta` | torque request before the limit (to the follower) |
| variables | `w`, `tau`, `alimentazione`, `tau_lim`, `xi` (integrator), `P_meccanica`, `P_el`, `P_resistenza` | |

**Equations.** Supply availability (no torque below 50 % voltage) and torque limit:
$$a=\mathrm{clip}_{[0,1]}\frac{v/V_\text{nom}-0.5}{0.4},\qquad \tau_\text{lim}=a\cdot\min\Bigl(\tau_\text{max},\ \ell\,\frac{P_\text{motore}}{\max(|\omega|,0.05\,\omega_\text{nom})}\Bigr)$$
Speed controller (PI with back-calculation anti-windup, tracking constant $T_i/2$), or torque follower:
$$\tau_u=K_p(\omega_\text{rif}-\omega+\xi),\qquad \dot\xi=\frac{\omega_\text{rif}-\omega}{T_i}+\frac{\tau-\tau_u}{K_pT_i/2}\qquad\text{or}\qquad \tau_u=\tau_\text{rif}$$
$$\tau=\mathrm{clip}_{[-\tau_\text{lim},\tau_\text{lim}]}(\tau_u),\qquad P_\text{mecc}=\tau\omega$$
$$P_\text{el}=\begin{cases}P_\text{mecc}/\eta_m&P_\text{mecc}\ge0\\ \max(-P_\text{rig,max},\ P_\text{mecc}\eta_m)&\text{braking}\end{cases},\qquad
P_\text{resistenza}=-P_\text{mecc}\eta_m+P_\text{el}\ \text{(braking)},\qquad i=\frac{P_\text{el}v}{v^2+100^2}$$
In regenerative braking only `P_rigenerazione_max` returns to the bus (steam TGs cannot absorb power); the rest is
dissipated in the converter braking resistor. Rotor inertia is in the shaft line.

**Examples and tests:** `Propulsion.Examples`: `TestPropeller` (`test_propeller.py`), `TestPropulsion` (naval ship,
25 kn, crash stop; `test_propulsion.py`), `TestContainerShip` (1 shaft, 2 motors in tandem, B-series–hull equilibrium,
crash stop against IMO; `test_container_ship.py`).

---

## 9. Controls

Package `SeaCore.Controls`: regulators and protections, as `block`s with signal connectors (`Modelica.Blocks`).
Notation: $\mathrm{clip}_{[a,b]}$ saturation; `LimPID` is the MSL PI with limits and its own anti-windup.

### 9.1 `MeanTemperatureController` — rod control on the mean primary temperature

| Kind | Name | Description |
|---|---|---|
| parameters | `T_rif` (295 °C), `T_rif_vuoto` (280 °C), `programma`, `usaCorrezione`, `k` (0.02 1/K), `Ti` (60 s), `z_start` | |
| options (off by default) | `usaAntiWindup` + `T_t` (5 s); `usaMismatch` + `G_mismatch` (20 K), `tau_mismatch` (60 s) | A-CTL-21, A-CTL-22 |
| inputs | `T_media` [K]; conditional `carico` (0…1), `correzione` [K], `z_applicato`, `vapore`, `potenza` (per unit) | |
| output | `z_cmd` | commanded withdrawal |
| variables | `T_rif_attuale`, `dT_mismatch` | |

**Equations.** Reference (sliding programme with the load if `programma`, plus the superheat correction):
$$T_\text{rif,att}=\begin{cases}T_\text{rif,0}+(T_\text{rif}-T_\text{rif,0})\,\mathrm{clip}_{[0,1]}(\text{carico}) & \texttt{programma}\\ T_\text{rif}&\text{otherwise}\end{cases}\;+\ \text{correzione}$$
Mismatch channel (rate compensation, no steady-state effect):
$$\Delta T_\text{mm}=G_\text{mm}\cdot\frac{\tau s}{1+\tau s}\bigl(\dot m_\text{vapore}^{pu}-P^{pu}\bigr)$$
PI on $e=T_\text{rif,att}+\Delta T_\text{mm}-T_\text{media}$, output limited to $[0,1]$ ($z_\text{cmd}=k\,e+\frac{k}{T_i}\int e$):
MSL `LimPID` by default, `PIAntiWindup` (§9.13) on the applied command with `usaAntiWindup`. Mean temperature above
the reference inserts the rods.

### 9.2 `RodWithdrawalBlock` — withdrawal prohibit on high start-up rate

| Kind | Name | Description |
|---|---|---|
| parameters | `sur_max` (1.5 dec/min), `sur_rilascio` (1.0), `n_min` (1e-6), `n_max` (0.15), `T_filtro` (2 s) | REF-105, A-CTL-18 |
| inputs | `n`, `z` (present position), `z_cmd_in` (from the controller) | |
| output | `z_cmd` | to the rod drive |
| variables | `sur`, `sur_misurato`, `blocco` | |

$$\mathrm{SUR}=\frac{60}{\ln10}\frac{\dot n}{\max(n,n_\text{min})},\qquad T_f\,\dot{\mathrm{SUR}}_m=\mathrm{SUR}-\mathrm{SUR}_m$$
$$\text{blocco}=n_\text{min}<n<n_\text{max}\ \land\ \bigl(\mathrm{SUR}_m>\text{sur}_\text{max}\ \lor\ (\text{pre(blocco)}\land\mathrm{SUR}_m>\text{sur}_\text{ril})\bigr)$$
$$z_\text{cmd}=\begin{cases}\min(z_\text{cmd,in},z)&\text{blocco}\\z_\text{cmd,in}&\text{otherwise}\end{cases}$$
(insertion is always allowed). Filtering avoids chattering (R-CS-6; `test_rod_withdrawal_block.py`).

### 9.3 `PressureController` — pressurizer pressure

Inputs `p`; outputs `Q_riscaldatori`, `apertura_spray`. Parameters `p_rif` (15.5 MPa), `Q0` (50 kW), `Q_max` (1.2 MW),
`k_risc` (5 W/Pa), `banda_spray` (0.1 MPa), `k_spray` (5e-6 1/Pa).
$$\dot Q_\text{risc}=\mathrm{clip}_{[0,Q_\text{max}]}\bigl(Q_0+k_\text{risc}(p_\text{rif}-p)\bigr),\qquad
a_\text{spray}=\mathrm{clip}_{[0,1]}\bigl(k_\text{spray}(p-p_\text{rif}-\Delta p_\text{banda})\bigr)$$

### 9.4 `SGLevelController` — three-element level control (U-tube SG, reference)

Inputs `livello`, `portata_vapore`; output `portata_alimento`. Parameters `livello_rif` (1.5 m), `k` (5 kg/s/m),
`Ti` (600 s); PI limited to ±40 kg/s.
$$\dot m_\text{alimento}=\max\Bigl(0,\ \dot m_\text{vapore}+\mathrm{PI}(\ell_\text{rif}-\ell)\Bigr)$$
The steam-flow feedforward prevents chasing shrink & swell with the wrong feedwater.

### 9.5 `FeedwaterControllerOT` — feedwater of a once-through SG (iPWR)

Load-demand feedforward plus a small PI on the steam pressure, with a cross-limit on the available power, an
optional runback after the turbine trip and an optional low-superheat limit.

| Kind | Name | Description |
|---|---|---|
| parameters | `p_rif` (5.5 MPa), `k` (1e-5 kg/s/Pa), `Ti` (60 s), `m_max` (60 kg/s), `m_progetto`, `dm_pid` (±2 kg/s), `dh_nom` (2.27 MJ/kg), `margine` (0.15), `dm_limite` (8 kg/s) | |
| runback | `usaSeguiPotenza`, `margine_potenza` (0.05), `k_T` (0.5 kg/s/K) | |
| superheat limit | `usaLimiteSurriscaldamento`, `surriscaldamento_min` (15 K), `k_surriscaldamento` (0.8 kg/s/K) | A-CTL-14 |
| inputs | `p_vapore`, `portata_richiesta` (from the load, not measured), `potenza_disponibile` (half the reactor power); conditional `seguiPotenza`, `errore_Tmedia`, `surriscaldamento` | |
| output | `portata_alimento` | |

**Equations.** Normal operation:
$$\dot m_\text{al}=\max\Bigl\{0,\ \min\Bigl[\min(m_\text{max},m_\text{prog}),\ (1+m)\frac{P_\text{disp}^+}{\Delta h_\text{nom}}+\Delta m_\text{lim},\ \bigl(\dot m_\text{rich}+\mathrm{PI}_{[\pm dm]}(p_\text{rif}-p_v)\bigr)^+\Bigr]-k_{sh}\,(\Delta T_{sh,\min}-\Delta T_{sh})^+\Bigr\}$$
After the turbine trip (`seguiPotenza`): feedwater follows the reactor power and pulls the primary back to the
reference:
$$\dot m_\text{al}=\mathrm{clip}_{[0,m_\text{max}]}\Bigl((1+m_P)\frac{P_\text{disp}^+}{\Delta h_\text{nom}}+k_T\,e_{T_\text{media}}\Bigr)$$

### 9.6 `SuperheatController` — minimum-superheat limiter (iPWR)

Input `surriscaldamento` (minimum over the SGs of the TGs in service); output `dT_rif` (correction of the mean
temperature reference, to `MeanTemperatureController.correzione`). Parameters `surriscaldamento_rif` (15 K), `k`
(0.1), `Ti` (300 s), `dT_max` (10 K).
$$\Delta T_\text{rif}=\mathrm{PI}_{[0,\Delta T_\text{max}]}\bigl(\Delta T_{sh,\text{rif}}-\Delta T_{sh}\bigr)$$
(upwards only: low superheat makes the primary hotter).

### 9.7 `TGSpeedController` — turbine governor

Inputs `w`, `correzione`; output `apertura`. Parameters `w_rif` (376.99 rad/s), `statismo` (0.04), `apertura0` (0.6),
`escursione` (0.8).
$$a=\mathrm{clip}_{[0.02,1]}\Bigl(a_0+\Delta a\,\frac{\omega_\text{rif}-\omega}{s\,\omega_\text{rif}}+\text{correzione}\Bigr)$$

### 9.8 `FrequencyController` — secondary frequency control

Input `w`; output `correzione` (common to the TGs). Parameters `w_rif`, `Ti` (30 s), `k` (20).
$$\dot x=\frac{k}{T_i}\,\frac{\omega_\text{rif}-\omega}{\omega_\text{rif}},\qquad \text{correzione}=\mathrm{clip}_{[-0.5,0.5]}(x)$$

### 9.9 `Protections` (2-loop) and `ProtectionsIPWR`

Latched plant protections that request the scram (`scram = causa > 0`); `causa` and `t_intervento` record the first
cause and time.
- `Protections`: inputs `p_prz`, `livello_gv[2]`, `scatto_turbine`; causes 1 low pressure ($<13.5$ MPa), 2 high
  pressure ($>17$ MPa), 3 low SG level ($<0.5$ m), 4 turbine trip; actuation after `ritardo` (0.5 s) of a persisting
  condition.
- `ProtectionsIPWR`: inputs `p_prz`, `surriscaldamento_gv[2]`, `scatto_turbine`, optional `inibito[2]`
  (`usaInibizione`: low superheat of module $k$ excluded when its TG has tripped); causes 1 low p, 2 high p,
  3 low superheat ($<5$ K, after `ritardo_surriscaldamento` = 10 s), 4 turbine trip (pressure and turbine causes after
  0.5 s). The low-superheat condition uses `pre(inibito)` to break the loop scram → TG trip → inhibition.

Core protections (overpower, outlet temperature, low flow) are in `Reactor.Components.ScramLogic` (§2.9).

### 9.10 `EmergencyLogic`

Inputs `scram`, `f` [Hz]; outputs `scatto_turbine`, `emergenza`, `avvio_diesel`. Parameters `ritardo_scatto` (1 s),
`f_min` (58 Hz).
$$\text{scatto\_turbine}=t\ge t_\text{scram}+t_\text{ritardo},\qquad \text{emergenza}=\text{scatto\_turbine}\lor\text{(latched)}\ f<f_\text{min},\qquad \text{avvio\_diesel}=\text{emergenza}$$
In emergency the loads are reduced to the essential ones and propulsion stops.

### 9.11 `BatteryManagement` — load levelling with the battery

The TGs take a rate-limited version of the switchboard load; the battery (§7.5) takes the difference, and slowly
restores its state of charge.

| Kind | Name | Description |
|---|---|---|
| parameters | `T_misura` (0.2 s), `dP_max` (5 MW/min), `T_inseguimento` (5 s), `E_nom`, `SOC_rif` (0.5), `T_ricarica` (1800 s), `P_ricarica_max` (3 MW), `T_antiwindup` (1 s) | |
| inputs | `P_carichi` [W], `SOC`, `P_rete` (power actually given by the battery) | |
| output | `P_rif` [W] | request to the battery (positive in discharge) |
| states | `P_misurato`, `P_TG` | both initialised at `P_carichi` |

$$T_m\dot P_m=P_\text{carichi}-P_m,\qquad P_\text{ric}=\mathrm{clip}_{\pm P_\text{ric,max}}\Bigl(E_\text{nom}\frac{SOC_\text{rif}-SOC}{T_\text{ric}}\Bigr)$$
$$\dot P_{TG}=\mathrm{clip}_{\pm\dot P_\text{max}}\Bigl(\frac{P_m+P_\text{ric}-P_{TG}}{T_\text{ins}}\Bigr)+\frac{P_m-P_\text{rete}-P_{TG}}{T_\text{aw}},\qquad P_\text{rif}=P_m-P_{TG}$$
The last term hands back to the TGs whatever the battery cannot give or take (converter or SOC limits).

### 9.12 `PIAntiWindup`

PI with back-calculation anti-windup on the command actually applied downstream (Åström–Hägglund).

| Kind | Name | Description |
|---|---|---|
| parameters | `k`, `Ti` (60 s), `T_t` (5 s), `yMax`, `yMin`, `y_start` | |
| inputs | `e`, `y_applicato` | error; command reaching the actuator |
| output | `y` | |

$$y_\text{lib}=k\,e+I,\qquad y=\mathrm{clip}_{[y_\text{min},y_\text{max}]}(y_\text{lib}),\qquad \dot I=\frac{k}{T_i}e+\frac{y_\text{appl}-y_\text{lib}}{T_t},\qquad I(0)=y_\text{start}-k\,e(0)$$
With no limit active ($y_\text{appl}=y=y_\text{lib}$) it is an ideal PI.

**Examples and tests:** `Controls.Examples.ControlsIPWR` (load steps of the iPWR without level;
`test_controls_ipwr.py`), `TestRodWithdrawalBlock` (`test_rod_withdrawal_block.py`).

---

## 10. Plant

Package `SeaCore.Plant`: the two complete ships. Both declare at the top level `inner Modelica.Fluid.System system`
and `inner Environment.ShipMotion nave`, and have the same external interface:

| Kind | Name | Description |
|---|---|---|
| inputs | `w_asse_rif` [rad/s], `scram_manuale` | telegraph (requested shaft speed, negative astern); manual scram |
| data | `dp`, `dgv`, `ds`, `dr`, `dn` | primary, SG, secondary, grid, ship (`dn = Propulsion.Data.ContainerShip()` for the ship of the papers) |
| scenario parameters | `v_start`, `P_hotel`, `t_scatto_TG[2]`, `t_perdita_pompa[...]` | initial speed, hotel load, manual TG trip and pump-loss times |
| switches (off by default) | `usaBypassTmedia`, `usaBatteria`, `usaBloccoEstrazione`, `usaAntiWindup`, `usaMismatch` (iPWR); `usaLimitePressione` (on) | see below |
| summary variables | `P_termica`, `P_turbine`, `P_elettrica`, `P_propulsione`, `P_asse`, `P_carichi`, `f`, `v_nodi`, `Q_mare`, `W_pompe`, `P_perdite_gen`, `M_secondario[2]` | balances in `test_*_ship.py` |

### 10.1 Common structure

- **Steam cycle**: two independent trains `linea[2]` (`TurbineLine`, §6.4) + `alimento[2]` (`FeedwaterSystem`,
  §6.5), one per SG and per TG; sea water at constant flow and temperature.
- **Turbogenerators**: `rotore[2]` (Inertia $J_{TG}$) between turbine and `gen[2]` (§7.1); breakers
  `interruttoreTG[2]` open after a TG trip when the electrical power falls below 0.1 MW (sequential trip, no
  overspeed); emergency stop valves `chiusuraRapida[2]` (first order, 0.3 s).
- **Switchboard**: `hotel` (PowerLoad: hotel or essential loads + frequency-driven braking resistor of the container
  ship, $P_\text{res}=P_\text{res,max}\,\mathrm{clip}_{[0,1]}\frac{f-61}{63-61}$), `ausiliari` (pump powers / 0.95 +
  pressurizer heaters), `diesel` (EmergencyDiesel in parallel at zero power), optional `batteria` +
  `gestioneBatteria` (`usaBatteria`, levelling propulsion + auxiliaries + hotel). Frequency
  $f=f_\text{nom}\,v_\text{hotel}/V_\text{nom}$.
- **Propulsion**: `motore[2]` (PropulsionMotor with power-management limit; with one shaft motor 2 is a torque
  follower of motor 1), `asse[nAssi]` (Inertia, initialised at steady state), `elica[nAssi]`, `scafo`.
- **Power management** (limit sent to the motors):
  $$\ell=r_\text{em}\cdot\min\Bigl(r_{TG},\ \mathrm{clip}_{[0,1]}\tfrac{f-58}{59.5-58},\ \ell_p\Bigr),\qquad
  \ell_p=\min_k\mathrm{clip}_{[0,1]}\frac{p_{v,k}-4.3\,\text{MPa}}{4.8-4.3\,\text{MPa}}$$
  ($r_{TG}$: available TG power minus hotel and auxiliaries, rate-limited, shed in 10 s; $r_\text{em}$: to zero in 30 s in
  emergency; $\ell_p$: low-steam-pressure limiter A-CTL-17 over the SGs of the TGs in service).
- **Bypass to the condenser**: opens on steam pressure above `p_bypass` (6.2 MPa, full in 0.5 MPa); with
  `usaBypassTmedia` (container ship, A-CTL-19) also on the mean-temperature error, as the load-rejection steam
  dump of PWRs:
  $$T_b\,\dot a_{T,k}=\mathrm{clip}_{[0,1]}\frac{T_m-T_\text{rif}-0.5}{3.5-0.5}\cdot\mathrm{clip}_{[0,1]}\frac{p_{v,k}-p_\text{lim,inizio}}{\Delta p_\text{consenso}}-a_{T,k}\quad(0\text{ if TG }k\text{ tripped})$$
  $a_\text{bypass}=\max(a_p,a_T)$.
- **Protections and emergency**: `scram` = manual ∨ plant protections; the core protections (§2.9) act inside the
  core; `logica` (EmergencyLogic, §9.10) trips the turbines 1 s after any scram, sheds loads, starts the diesel.
- **Pressure**: `regPressione` (§9.3). **Frequency**: `regVelocita[2]` (§9.7) + `regFrequenza` (§9.8).

### 10.2 `IPWRShip` — ship with the iPWR (main plant)

180 MWt, `Primary.IntegralPrimary` (§4.8, with `scambioGV=DittusBoelter`, neutron source $S=1.65\cdot10^{-3}$ 1/s),
two once-through modules `gv[2]` (replaceable `SGModule`, default `HelicalSteamGeneratorQS(m=4)`, initialised on
the design-point profiles), shell node $i$ connected to module node $n+1-i$.

Specific elements:
- **PRHRS**: `prhrsEq[2]` (EquivalentPRHRS, default with `prhrsEquivalente=true`) or the fluid `prhrs[2]`;
  `usaPRHRS` (default true). The PRHRS signal is any scram; when the valves open, main steam (turbine and bypass) and
  feedwater (`mfiv[2]`, ValveLinear with first-order stroke) are isolated: `isolato[k]`. `collettore[2]` (small
  Volume) mixes feedwater and PRHRS return at the module inlet.
- **Rod control**: `regBarre` (§9.1) with constant mean temperature 295 °C (`programma=false`) raised by
  `regSurriscaldamento` (§9.6, on the minimum superheat over the SGs of the TGs in service); optional
  `bloccoEstrazione` (§9.2, `usaBloccoEstrazione`), anti-windup and mismatch channel (switches, off by default).
- **Feedwater**: `regAlimento[2]` (§9.5) with runback (`seguiPotenza` = TG $k$ tripped), superheat limit and design
  cap. Demand $=(\dot m_\text{turbina}+\dot m_\text{bypass})\,p_\text{rif}/p_v$; available power: half the reactor power
  with both TGs, at least the turbine-steam power with one TG, at most hot standby (5 % of a module) for the SG of a
  tripped TG. With the feedwater isolated the request is 0 (minimum-flow recirculation).
- **Protections**: `protezioni` (ProtectionsIPWR, §9.9) with low superheat inhibited on the module of a tripped TG.
- **Propulsion limit with one TG**: `P_TG_singolo` = 27.5 MW (what one module can superheat at the design flow,
  A-CTL-14), 29 MW per TG with both.

### 10.3 `LoopPWRShip` — ship with the 2-loop PWR (reference)

`Primary.LoopPrimary` (§4.7) with `UTubeSteamGenerator` `gv[2]` (§5.4), saturated steam. Differences from 10.2:
- rod control with the **sliding mean-temperature programme** (`programma=true`, 280 → 295 °C with the turbine
  load = admitted steam / (2 × 40 kg/s), through a 60 s first-order filter), no superheat controller;
- **three-element level control** `regLivello[2]` (§9.4) on the total steam leaving each SG;
- `Protections` (§9.9) with low SG level instead of low superheat;
- no PRHRS, no feedwater isolation; one primary pump per loop (`t_perdita_pompa[2]`).

### 10.4 Scenarios (`Plant.Examples`)

Each scenario extends a base model that contains the ship (`impianto`) and a telegraph table (`telegrafo`). The
container-ship versions are in `Plant.Examples.ContainerShip` and set `dn = Propulsion.Data.ContainerShip()`,
`usaBloccoEstrazione=true`, `usaBypassTmedia=true`. Disturbances start at 1500 s, after the settling of the steam
cycle.

| Scenario (`…` = 2-loop, `…IPWR` = iPWR) | Event |
|---|---|
| `SteadyState` | design speed, settling and holding of the steady state |
| `LoadChange` | full ahead → half power (300 s ramp), back after a plateau |
| `CrashStop` | full ahead → 70 % astern in 120 s (container ship) |
| `HeavySea` | roll, pitch, heave (container ship: ±10°/25 s, ±2°/10 s, ±0.5 m/s²/10 s) |
| `Scram` | manual scram: turbine trip, decay heat removal (PRHRS for the iPWR), diesel |
| `PumpLoss` | loss of one primary pump (iPWR: 1 of 4) |
| `TurbineTrip` | trip of TG 1: TG 2 takes the load, SG 1 steam to the bypass |
| `Blackout` | trip of both TGs without scram: diesel, reactor at power on the bypass |
| `CrashStopBattery`, `CrashStopBatteryIPWR`, `CrashStopAntiWindupIPWR`, `CrashStopMismatchIPWR` | crash stop with the options: battery on the switchboard, anti-windup and mismatch channel of the rods |
| `LoadMap` | steady-state map against load (`mappatura_regime.py`) |

Tests: `test_loop_pwr_ship.py`, `test_scenarios.py`, `test_scenarios_ipwr.py`, `test_crash_stop_cases.py`
(`--nave portacontainer|militare`).
