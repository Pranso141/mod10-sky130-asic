# Running the flow

Use Bash, Make, Python 3 and coreutils from the repository root. For simulation on Ultramarine install the dependencies with `sudo dnf install iverilog make python3`. GTKWave and KLayout are optional viewers.

The original session used Cadence Genus and Innovus 25.10-p002_1, Stylus Common UI, and Ciel revision 8afc8346a57fe1ab7934ba5a6056ea8b43078e71. Use a licensed shell for implementation.

```bash
export SKY130A="$HOME/.ciel/ciel/sky130/versions/8afc8346a57fe1ab7934ba5a6056ea8b43078e71/sky130A"
make test
make gls
make prepare
cd build/flow
genus
```

At the Genus prompt run `source scripts/synth.tcl`. Check unresolved cells and review outputs and reports before exiting Genus. From the same build/flow directory run `innovus -stylus`, then `source scripts/pnr.tcl` at its prompt. Review the log and both connectivity scopes even if stream-out completes. The flow uses the newly mapped netlist and SDC.

The preparation step copies the source and flow scripts to an isolated run directory. It refuses to overwrite an existing run. Rename that directory to retain it before preparing another. To inspect the original layout from the repository root use `klayout results/pnr/modten.gds`.

The supplied scripts in archive/ retain the old relative paths and PDK lookup for comparison. Use scripts/ for a new run. The reconstruction is untested in Cadence and changes operation order, so expect differences from the archived layout.
