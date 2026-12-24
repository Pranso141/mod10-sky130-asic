# How the counter fits on silicon

[Project overview](../README.md) · [Debugging timeline](debugging.md) · [Final DEF](../results/pnr/modten_final.def)

The [floorplan commands](../scripts/pnr.tcl) request a 30 × 30 µm core with 12 µm margins. The DEF records what Innovus actually built. Its distance unit is 0.001 µm, so divide each integer coordinate by 1,000. The calculations below reconstruct this run from those coordinates.

## From 30 µm to 65 sites

Read the DEF lines beginning with `ROW`. Each row contains 65 sites with an x step of 460 database units. Consecutive rows start 2,720 units apart. This gives a `unithd` site of 0.46 × 2.72 µm.

| Quantity | Calculation | Result |
| --- | --- | --- |
| Core width | 30 / 0.46 ≈ 65.22 → 65 × 0.46 | 29.90 µm |
| Core height | 30 / 2.72 ≈ 11.03 → 11 × 2.72 | 29.92 µm |
| Left and right margins | 26 × 0.46 | 11.96 µm each |
| Bottom and top margins | 35 × 0.34, consistent with the met1 Y pitch | 11.90 µm each |
| Die width | 11.96 + 29.90 + 11.96 | 53.82 µm |
| Die height | 11.90 + 29.92 + 11.90 | 53.72 µm |

The lower-left core corner is (11.96, 11.90) µm. Adding the snapped width and height gives (41.86, 41.82) µm. Compare those values with `FE_CORE_BOX_*` and the die with `DIEAREA`. The grid arithmetic explains the observed geometry without assuming a universal rounding rule.

## Why the core looks sparse

Each site covers 0.46 × 2.72 = **1.2512 µm²**. Count the instances in the DEF’s COMPONENTS section, then multiply each filler count by its width in sites.

| Category | Instances | Sites | Area (µm²) |
| --- | ---: | ---: | ---: |
| Well taps | 33 | 33 | 41.2896 |
| Fillers | 104 | 558 | 698.1696 |
| Mapped logic including registers | 16 | 124 | 155.1488 |
| Total | 153 | 715 | 894.6080 |

- The 11 rows contain 65 × 11 = 715 sites.
- Filler widths account for 60 × 8 + 5 × 4 + 19 × 2 + 20 × 1 = 558 sites.
- Logic occupies 715 − 33 − 558 = 124 sites. Its area rounds to **155.149 µm²**, matching the independent [Genus area report](../reports/synth/genus_area.rpt).
- Logic covers **17.34%** of the whole core (124 / 715). With taps excluded, 682 sites or 853.3184 µm² remain. Logic utilization on that basis is **18.18%** (124 / 682).

The [Innovus screenshot](images/modten_innovus.png) shows a small cluster of logic even though the rows are filled. The generous floorplan makes the rings and rails easy to inspect. A denser design would need a new placement and routing check.

## Tap positions

The 13 µm interval corresponds to floor(13 / 0.46) = 28 sites, or **12.88 µm**. Each row has taps at 0, 12.88 and 25.76 µm relative to the left core edge. Adding 11.96 gives the DEF x coordinates 11960, 24840 and 37720. Three taps per row across 11 rows give 33 taps. Position alone cannot prove electrical continuity.

## Power rings and via arrays

![Top-level routes and supply rings](routing.svg)

In SPECIALNETS, the vertical sides are on met4 and horizontal sides on met5. The wire width is 1.60 µm. For example, the left VPWR centerline is x = 10.16 µm. Its two edges are 10.16 ± 0.80, so the gap from its inner edge to the core is 11.96 − 10.96 = 1.00 µm.

| Net | Outward distance from core to outer edge | Lower-left (µm) | Upper-right (µm) |
| --- | --- | --- | --- |
| VPWR | 1.00 + 1.60 = 2.60 µm | (9.36, 9.30) | (44.46, 44.42) |
| VGND | 2.60 + 1.60 gap + 1.60 width = 5.80 µm | (6.16, 6.10) | (47.66, 47.62) |

Each supply has six met1 rails. Each rail connects at both ends through three layer transitions. Four met4-to-met5 corners complete the ring. That gives **6 × 2 × 3 + 4 = 40 via instances per net**. A via instance may contain multiple cuts. Cross-check the DEF’s VIAS and SPECIALNETS sections.

| Transition | Instances per net | ROWCOL | Cuts per net |
| --- | ---: | --- | ---: |
| met1 → met2 | 12 | 1 × 5 | 60 |
| met2 → met3 | 12 | 1 × 4 | 48 |
| met3 → met4 | 12 | 1 × 4 | 48 |
| met4 → met5 | 4 | 1 × 1 | 4 |
| Total | 40 | | 160 |

## Why the I/O paths have only half a cycle

The [SDC](../scripts/constraints.sdc) defines rising edges at 0 and 10 ns and a falling edge at 5 ns. The I/O constraints use rising edges. The counter registers use falling edges. The [final timing report](../reports/pnr/innovus_timing.rpt) shows zero clock latency to the printed precision. All values below are in ns.

| Calculation | Path 1 · nrst → count_reg[1]/D | Path 2 · count_reg[2]/CLK_N → count[2] |
| --- | --- | --- |
| Launch → capture | 0.000 → 5.000 | 5.000 → 10.000 |
| Required time | 5.000 − 0.187 setup − 0.250 uncertainty = 4.563 | 10.000 − 2.000 output delay − 0.250 uncertainty = 7.750 |
| Data arrival | 2.000 input delay + 0.164 + 0.108 = 2.272 | 5.000 launch + 0.435 clock-to-Q = 5.435 |
| Setup slack | 4.563 − 2.272 = **+2.291** | 7.750 − 5.435 = **+2.315** |

The two input-path gate delays come from `o21ai_0` and `nor3b_1`. Both paths meet the reported setup constraints. The [clock optimization summary](../reports/pnr/cts-setup.rpt) gives **+8.539 ns** worst register-to-register slack and **+2.312 ns** overall at that earlier stage. Falling-edge registers have a full cycle between successive falling edges. Comparing the groups explains why the I/O budget matters here. These figures cannot establish maximum frequency or hold closure.
