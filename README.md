# Mod10ASIC · SKY130 decade counter

A 4-bit counter taken from Verilog through Cadence Genus and Innovus to a [routed GDSII layout](results/pnr/modten.gds). The design uses the SKY130 high-density standard cells and a 10 ns clock constraint.

**Status — GDS exported, physical verification open.** Innovus reported zero DRC violations and a clean regular-net check. The last all-net check still reported 76 violations on VGND. See the [debugging record](docs/debugging.md) before using the layout.

<img src="docs/routing.svg" width="510" alt="Top-level metal routes extracted from the modten GDS, with inputs at left and outputs at right">

*Top-level routing only. Orange and violet show the outer power rings. Cell internals and via instances are hidden. Open the GDS in KLayout for the full hierarchy.*

## Counter behavior

On each falling edge of `clk`, a low `nrst` clears `count[3:0]` synchronously. Otherwise 0–8 increment, 9 wraps to 0, and unused binary states 10–15 recover to 0. A reset pulse entirely between falling edges has no effect. Drive reset across a falling edge before relying on the output.

## Run the tests

From the repository root with GNU Make and Icarus Verilog installed, run `make test`. Open `build/rtl/tb_modten.vcd` with GTKWave. The [testbench](tb/tb_modten.v) checks clock polarity, wraparound, reset pulses and boundaries, illegal states and seeded random resets. The runner checks the printed result because the bench uses `$finish` even on failure.

For functional simulation of the archived Genus netlist, set `SKY130A` to the installed sky130A directory and run `make gls`. This uses the PDK Verilog models with unit delay and skips direct register injection. It does not annotate the SDF.

## Results from the archived run

| Measurement | Result | Evidence |
| --- | ---: | --- |
| Mapped cells | 16 | [Genus area](reports/synth/genus_area.rpt) |
| Mapped cell area | 155.149 µm² | [Cell breakdown](reports/synth/genus_gates.rpt) |
| Estimated synthesis power | 23.7613 µW | [Genus estimate](reports/synth/genus_power.rpt) |
| Die dimensions | 53.82 × 53.72 µm | [Final DEF](results/pnr/modten_final.def) |
| Smallest slack in five reported late paths | +2.291 ns | [Innovus timing](reports/pnr/innovus_timing.rpt) |
| Archived gate-level waveform | 155 passed, 0 failed | [Counter extraction](reports/gls.txt) |

The limiting reported path starts at `nrst` and ends at the D pin of count bit 1. The I/O constraints reference the rising edge and the register captures on the falling edge, leaving a half-cycle timing window. These results cover one TT view at 25 °C and 1.80 V. Power is an estimate. Hold closure, other corners, extracted LVS and independent GDS DRC remain unverified.

## Project guide

- [RTL](rtl/modten.v) and [testbench](tb/tb_modten.v) are the original sources.
- [Flow instructions](docs/flow.md) explain PDK selection, synthesis and the reconstructed Innovus sequence.
- [Synthesis outputs](results/synth/) include the mapped netlist, constraints and SDF. [Physical outputs](results/pnr/) include the GDS, DEF and final netlist.
- [Reports](reports/) separate early diagnostics from later checks. Host and home-directory fields have been sanitized.
- `make verify` checks archived file hashes and regenerates the routing preview from the GDS. New simulation and implementation outputs stay under `build/`.

## Attribution and distribution

Design by Pranav Sapkale. The stream includes merged SKY130 standard-cell geometry. The Cadence tools, PDK installation and saved session database are external dependencies. Review the applicable SKY130 cell-library notices and tool-output terms before redistribution. No project license has been selected.
