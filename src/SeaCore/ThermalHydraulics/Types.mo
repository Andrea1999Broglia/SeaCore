within SeaCore.ThermalHydraulics;
package Types "Types of the Termoidraulica package"
  extends Modelica.Icons.TypesPackage;

  type Initialization = enumeration(
      Regime "Steady state: zero derivatives of pressure, enthalpy and flow",
      RegimePressione "Pressures and flows at steady state, enthalpy = h_start (needed at zero flow)",
      ValoriStart "Pressure, enthalpy and flow at their start values")
    "Initialization mode of the fluid components";

  type HeatTransferModel = enumeration(
      Ideale "No resistance: the heat port is at the fluid temperature",
      Costante "Constant heat transfer coefficient alpha_nom",
      DittusBoelter "Nu = 0.023 Re^0.8 Pr^n, blended with laminar flow (Nu = 3.66); single phase only",
      Bifase "Dittus-Boelter in single phase, Chen in boiling, Groeneveld after dryout (once-through SG)")
    "Heat transfer model between fluid and wall";

  type FrictionModel = enumeration(
      Nominale "Quadratic in the flow, scaled from dp_nom (independent of density)",
      Darcy "Darcy-Weisbach with IF97 properties; Friedel multiplier in two phase; Ito factor for helical tubes")
    "Friction model of Tubo";

  type TwoPhaseFrictionModel = enumeration(
      FriedelIto "All-liquid friction x Friedel multiplier (straight tubes) x Ito coil factor with the homogeneous viscosity",
      Colombo "Helical-coil correlation of Colombo (2013), fitted on SIET data: Lockhart-Martinelli (C = 10) x Dean and density corrections (coils only)")
    "Two-phase friction correlation of the Darcy model";
end Types;
