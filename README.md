# Mod10ASIC · SKY130 decade counter

**Pranav Sapkale** · Verilog → Cadence Genus → Cadence Innovus → KLayout

A 4-bit synchronous modulo-10 counter implemented in the SKY130 high-density standard-cell library. The design counts on falling clock edges and wraps from 9 to 0.

| Clock target | Mapped area | Estimated power | Minimum reported late slack |
| :---: | :---: | :---: | :---: |
| **100 MHz** | **155.149 µm²** | **23.7613 µW** | **+2.291 ns** |

[![Exported modten GDSII in KLayout showing the rings, cell rows and signal routing](docs/images/final_modten.png)](docs/images/final_modten.png)

*The [exported GDSII](results/pnr/modten.gds) in KLayout. The two inputs enter from the left and the four count outputs leave on the right.*

## Verification

| Check | Result | Source |
| --- | ---: | --- |
| RTL simulation | **167/167 passed** | [Icarus Verilog run](reports/rtl.txt) |
| Gate-level simulation | **155/155 passed** | [Archived waveform counters](reports/gls.txt) |
| Innovus geometry DRC | 0 violations | [Geometry report](reports/pnr/modten.geom.rpt) |
| Regular-net connectivity | 0 violations | [Regular nets](reports/pnr/modten.conn.rpt) |
| All-net connectivity | **76 VGND violations** | [All nets](reports/pnr/all-nets.rpt) |

The RTL test injects six unused states and checks both injection and recovery. Gate-level simulation skips those 12 checks.

**Physical signoff remains open.** The regular-net check excludes the outstanding ground-network issues. See the [debugging record](docs/debugging.md) for the VGND findings, clock optimization and stream-out warnings. Independent GDS DRC, LVS and multi-corner hold closure remain unverified.

## Implementation statistics

| Metric | Result | Source |
| --- | --- | --- |
| Clock period and uncertainty | 10 ns and 0.25 ns | [SDC](scripts/constraints.sdc) |
| Timing corner | Typical, 25 °C, 1.80 V | [MMMC view](scripts/mmmc.tcl) |
| Genus mapped cells | 16 total · 4 flip-flops, 2 inverters, 10 other logic cells | [Gate report](reports/synth/genus_gates.rpt) |
| Mapped cell area | 155.149 µm² · 64.5% sequential | [Area](reports/synth/genus_area.rpt) |
| Synthesis power estimate | 23.7613 µW | [Power](reports/synth/genus_power.rpt) |
| Synthesis setup slack | +2.349 ns | [Genus timing](reports/synth/genus_timing.rpt) |
| Smallest slack among five late paths | +2.291 ns | [Innovus timing](reports/pnr/innovus_timing.rpt) |
| Core and die dimensions | 29.90 × 29.92 µm core · 53.82 × 53.72 µm die | [Floorplan](results/pnr/modten_final.def) |
| Physical instances | 153 total · 16 mapped cells, 33 well taps, 104 fillers | [DEF components](results/pnr/modten_final.def) |

The tightest reported path runs from `nrst` to `count_reg[1]/D`. The input delay references the rising edge and the register captures on the falling edge, leaving a 5 ns window at the 100 MHz target.

## What I learned from the layout

The first surprise was how little of the core the counter occupies. The final DEF lists 153 instances, but only 16 implement logic. The other 137 are taps and fillers.

| Question | What the files show |
| --- | --- |
| Why did a 30 × 30 µm request become 29.90 × 29.92 µm? | The core fits 65 whole sites across and 11 rows vertically. |
| How much of the core implements logic? | 124 of 715 sites, or 17.34% overall. Excluding 33 taps gives **18.18%**. |
| How do the rails reach the rings? | Each supply uses six rails, 40 via instances and 160 individual cuts. |
| Why is reset the tightest reported path? | The rising-edge input reference and falling-edge capture leave 5 ns. Required time of 4.563 ns minus arrival of 2.272 ns gives **+2.291 ns**. |
| What did the clean checks establish? | The final geometry and regular-net checks passed. The unrestricted check still flagged VGND. |

[Work through the geometry and timing calculations](docs/calculations.md) · [Trace the errors and fixes](docs/debugging.md) · [Read the original diagnostics](reports/pnr/session-excerpts.txt)

Run `python3 tools/check_learning.py` from the repository root to check site counts, via arrays and both I/O slack calculations against the archived files. This uses only the Python standard library.

## Physical design

[![Innovus routed design with supply rings, cell rows and stream-out console](docs/images/modten_innovus.png)](docs/images/modten_innovus.png)

*Cadence Innovus 25.1 after routing. The VPWR and VGND rings surround the core. Horizontal rails cross the standard-cell rows.*

<details>
<summary>Inspect top-level metal routing</summary>

<img src="docs/routing.svg" width="510" alt="Top-level metal routes extracted from the modten GDS, with inputs at left and outputs at right">

*Top-level routing only. Orange and violet show the outer power rings. Cell internals and via instances are hidden. Open the GDS in KLayout for the full hierarchy.*

</details>

<details>
<summary>View the original export directory</summary>

![Original outputs folder containing GDSII, DEF, netlists, SDC, SDF and local database](docs/images/outputs.webp)

The repository separates [synthesis files](results/synth/) from [physical design files](results/pnr/). The Innovus database stays local.

</details>

## Counter behavior

On each falling edge of `clk`, a low `nrst` clears `count[3:0]` synchronously. Otherwise 0–8 increment, 9 wraps to 0, and unused binary states 10–15 recover to 0. A reset pulse entirely between falling edges has no effect. Drive reset across a falling edge before relying on the output.

## Run the tests

From the repository root with GNU Make and Icarus Verilog installed, run `make test`. Open `build/rtl/tb_modten.vcd` with GTKWave. The [testbench](tb/tb_modten.v) checks clock polarity, wraparound, reset pulses and boundaries, illegal states and seeded random resets. The runner checks the printed result because the bench uses `$finish` even on failure.

For functional simulation of the archived Genus netlist, set `SKY130A` to the installed sky130A directory and run `make gls`. This uses the PDK Verilog models with unit delay and skips direct register injection. It does not annotate the SDF.

## Project guide

- [RTL](rtl/modten.v) and [testbench](tb/tb_modten.v) are the original sources.
- [Flow instructions](docs/flow.md) explain PDK selection, synthesis and the reconstructed Innovus sequence.
- [Synthesis outputs](results/synth/) include the mapped netlist, constraints and SDF. [Physical outputs](results/pnr/) include the GDS, DEF and final netlist.
- [Reports](reports/) separate early diagnostics from later checks. Host and home-directory fields have been sanitized.
- `make verify` checks archived file hashes and regenerates the routing preview from the GDS. New simulation and implementation outputs stay under `build/`.

## Attribution and distribution

Design by Pranav Sapkale. The stream includes merged SKY130 standard-cell geometry. The Cadence tools, PDK installation and saved session database are external dependencies. Review the applicable SKY130 cell-library notices and tool-output terms before redistribution. No project license has been selected.
