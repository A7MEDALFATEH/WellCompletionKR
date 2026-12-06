# Lecture discrepancies

The supplied *Well Completion Operations* PDF is 135 pages. Page numbers below use its 1-based order.

| Location | Printed material | Interpretation in the simulator |
|---|---|---|
| pp. 57–61 | The program moves from step 13 to 15, uses 16 at both the end of p. 60 and start of p. 61, and finishes at 19. | The mission uses chapter and decision identifiers and groups the sequence by engineering objective. |
| pp. 90–92 and 123–125 | The text directs the reader to `h_p/r_w`. Figure 1-40 labels the parameter `h/r_w` and its case A inset uses full productive thickness. The worked diagram likewise uses `25/0.375 = 66.67`. | Use `h_t/r_w ≈ 66.67` for the drawn case and `b = 15/25 = 0.60`. The digitized chart gives approximately 1.73 for partial-penetration skin. The slide guide reads 1.8 and the final sum uses 1.7. Applying `h_p/r_w = 40` to the same digitization would yield approximately 1.41. |
| pp. 116 and 127–132 | The example applies the one-sided configuration chart without establishing that its printed wellbore diameter matches the radius used in the radial problem. The example reports a chart skin of 4.25 and a corrected value of 6.88. | Treat the chart lookup as the lecture's representative geometry. The correction multiplies the selected chart reading by `25/15`. The printed value 4.25 would give 7.0833. |
| pp. 87, 115 and 117 | The derivation specifies 0.00708. The example graphic prints 0.007, yet the reported ideal rate of 3,383.5 STB/d aligns with 0.00708. | Use the same 0.00708 field-unit constant in both rate equations and its reciprocal in the skin pressure term. |
| p. 119 | The example assumes zero formation skin because no altered-zone information was supplied. | Retain zero formation skin as an example assumption. The laboratory lets the user vary formation properties independently. |
| pp. 133–134 | The example writes `0 + 6.88 + 1.7 = 8.59`, whereas the displayed terms sum to 8.58. It uses 8.58 elsewhere and reports 1,555.4 STB/d, 528.74 psi skin pressure drop and 47% efficiency. Its shown pressure substitution gives 527.62 psi when the stated values are used. | Recompute rates, pressure and efficiency from one consistent set of checked terms. Keep the printed result as a distinct reference so the difference can be discussed. |

## Figure 1-40 digitization

The chart image was extracted directly from p. 92. The trace followed curve labels for `h_t/r_w` of 20, 50, 100 and 200. A cross-check overlaid the traced paths on the scan and confirmed that they reached the correct curve labels. The curve is sampled in 0.05 steps of `b` from 0.10 through 0.80. Its horizontal grid is linear. Its skin axis is logarithmic, calibrated against three decades of the scan. Interpolation uses log skin across the linear `b` axis and uses log radius ratio between the digitized curves. Outside the sampled domain, use a separately sourced manual reading.

The scanned grid and curve thickness limit precision. Read displayed chart outputs as approximate, with a practical uncertainty of around 5% near the worked example. No formal uncertainty interval was established. Figure 1-42 uses its separate scanned axes and its own limited domain.

## Independent check

Using the lecture's printed configuration reading as a manual input of 4.25 and the independent Figure 1-40 reading of 1.73426 gives corrected configuration skin 7.08333 and total skin 8.81759. With the stated reservoir inputs, the steady-state model gives **3,383.58 STB/d ideal**, **1,552.16 STB/d actual**, **541.27 psi** skin pressure drop and **45.87%** efficiency. The independently digitized configuration chart can give a slightly different result because it measures a scan. [Engineering model](ENGINEERING_MODEL.md)
