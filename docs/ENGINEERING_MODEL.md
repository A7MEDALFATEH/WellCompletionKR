# Engineering model

The experiments are classroom models. They use illustrative inputs, schematic equipment states and idealized flow. The 3D views provide qualitative explanations of the calculations and flow paths.

## Hydraulic packer and flow control

Piston force is computed from the net pressure and the effective area.

```text
ΔP = P_internal − P_opposing
F = ΔP × A_eff
F [kN] = F [lbf] × 0.004448221615
```

Pressures are entered in psi and area in in², so the product is lbf. Each pressure must be finite and nonnegative. The effective area must be finite and strictly positive. The force is signed. The travel display clamps the ratio of force to an illustrative 8,000 lbf set point to the interval from zero to one. The set point is a teaching parameter without a manufacturer rating.

Flow-control demonstrations use qualitative opening and signed flow states for a sleeve, a check valve and a subsurface safety valve. Arrows illustrate direction and relative opening. The drive control is dimensionless and the leakage depiction represents a selected fault. No volumetric rate or barrier integrity follows from this state model.

## Formation skin

A concentric altered-permeability zone surrounds a vertical well in an idealized homogeneous formation.

```text
S_fm = (k / k_skin − 1) × ln(r_skin / r_w)
```

The original permeability `k` and altered-zone permeability `k_skin` are positive and expressed in mD. All radii are measured in feet with `0 < r_w ≤ r_skin < r_e`. A less permeable near-wellbore zone gives positive skin. Equal permeabilities give zero. A more permeable zone gives negative skin for a zone with nonzero radial extent.

The radius plot shows the normalized pressure recovery relative to the wellbore. Between the well and the skin radius it uses `(k/k_skin) × ln(r/r_w)`. Beyond the skin radius it adds `ln(r/r_skin)` to the full near-zone contribution. The result is divided by the total two-zone radial resistance at `r_e`, giving zero at `r_w` and one at `r_e`. [Hawkins technical note](https://blasingame.engr.tamu.edu/z_zCourse_Archive/P324_03A/Lecture_Refs_%28pdf%29/P324_Mod2_02_Hawkins_%28Tech_Note_AIME_Trans_1956%29_%28Add%29.pdf)

## Partial penetration and configuration skin

```text
b = h_p / h_t
S_c,corrected = S_c,chart / b
```

The productive thickness `h_t` and contributing interval `h_p` are in feet and require `0 < h_p ≤ h_t`. The partial-penetration skin `S_pp` and chart configuration skin `S_c,chart` can be supplied manually. Keep each entered value with its source and assumptions when using it in class. The built-in chart reader uses a limited set of digitized lecture curves. It reports readings within the sampled domain, with manual input available for other source values. [Figure digitization and discrepancies](LECTURE_DISCREPANCIES.md)

## Completion efficiency

The single-phase, steady-state oil model assumes a circular drainage region, a vertical well, a constant-property Darcy-flow representation and fixed pressure at the outer boundary. The skin terms are combined as a classroom approximation.

```text
S_t = S_fm + S_pp + S_c,corrected
L = ln(r_e / r_w)
J = 0.00708 × k × h / (μ_o × B_o)
q_ideal = J × ΔP / L
q_actual = J × ΔP / (L + S_t)
FE = q_actual / q_ideal
ΔP_skin = q_actual × S_t / J
```

The rounded field-unit conversion constant 0.00708 uses natural logarithms with permeability in mD, productive thickness and radii in ft, drawdown in psi, dynamic viscosity in cP, formation volume factor in reservoir barrels per stock tank barrel, and rate in stock tank barrels per day. Skin and efficiency are dimensionless. The skin pressure contribution is in psi. Positive skin lowers flow at fixed drawdown. Valid negative skin raises flow and gives a negative pressure contribution relative to the ideal case. The calculation requires positive drawdown, nonnegative partial-penetration skin and a denominator `L + S_t` greater than 0.0001. Extreme results near that boundary show mathematical sensitivity and exceed the educational model's practical interpretive range. [Texas A&M steady-state Darcy-flow lecture](https://blasingame.engr.tamu.edu/z_zCourse_Archive/P620_20C/P620_20C_Lectures_%28working_lectures%29/P620_20C_Lec_13_%28Work%29_Mod3_FunFld_01_SSDarcy_%28pdf%29.pdf)

The illustrative reference case uses 100 mD, 25 ft, 0.5 cP, 1.4 RB/STB, 660 ft outer radius, 0.375 ft well radius and a baseline drawdown of 1,000 psi. These inputs match the supplied lecture example on pp. 116–134. The worked-example preset assumes zero formation skin and uses the Figure 1-40 and Figure 1-42 readings. Its results reflect the selected chart readings and consistent arithmetic. [Comparison with the printed result](LECTURE_DISCREPANCIES.md)

## Mission evaluation

The mission uses a separate illustrative scenario to connect design decisions and modeled flow resistance. Its formation, configuration and connection skin terms are teaching inputs chosen from a few scenario states. Its dimensionless flow-efficiency reference uses `ln(250 m / 0.10 m) − 0.75` in a simplified pseudosteady radial formulation. The laboratory instead uses the steady-state formulation above. Mission rubric scores track conceptual understanding, engineering decisions, safety awareness and relative cost awareness. They are scored separately from the flow-efficiency calculation and represent the specific classroom scenario.
