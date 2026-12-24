#!/usr/bin/env bash
set -euo pipefail
case "$1" in
    test) run=rtl; args=(rtl/modten.v) ;;
    gls) run=gls
         models="${SKY130A:?Set SKY130A first}/libs.ref/sky130_fd_sc_hd/verilog"
         args=(-DGATE_LEVEL -DFUNCTIONAL '-DUNIT_DELAY=#1' "$models/primitives.v"
               "$models/sky130_fd_sc_hd.v" results/synth/modten_netlist.v) ;;
    *) exit 2 ;;
esac
mkdir -p "build/$run"
iverilog -g2005 -s tb_modten -o "build/$run/test.vvp" "${args[@]}" tb/tb_modten.v
cd "build/$run"
vvp test.vvp | tee simulation.log
grep -Eq '^Checks Failed *: 0$' simulation.log
grep -Eq '^RESULT *: ALL TESTS PASSED$' simulation.log
if grep -Fq '[FAIL]' simulation.log; then exit 1; fi
