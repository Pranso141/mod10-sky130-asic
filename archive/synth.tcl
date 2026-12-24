set PDK_DIR "$::env(HOME)/.ciel/ciel/sky130/versions"
set LIB_FILE [lindex [glob "$PDK_DIR/*/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"] 0]

set_db init_hdl_search_path {.}
read_libs $LIB_FILE

read_hdl modten.v
elaborate modten
check_design -unresolved

read_sdc scripts/constraints.sdc

# Run step-by-step interactively (or run the full script)
syn_generic
syn_map
syn_opt

write_hdl     > outputs/modten_netlist.v
write_sdc     > outputs/modten_mapped.sdc
write_sdf     > outputs/modten_synth.sdf
report_timing > reports/genus_timing.rpt
report_area   > reports/genus_area.rpt
report_power  > reports/genus_power.rpt
report_gates  > reports/genus_gates.rpt
