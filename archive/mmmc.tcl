set PDK_DIR "$::env(HOME)/.ciel/ciel/sky130/versions"
set LIB_FILE [lindex [glob "$PDK_DIR/*/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"] 0]

create_library_set      -name lib_tt  -timing [list $LIB_FILE]
create_timing_condition -name tc_tt   -library_sets [list lib_tt]
create_rc_corner        -name rc_typ  -temperature 25
create_delay_corner     -name dc_tt   -timing_condition tc_tt -rc_corner rc_typ
create_constraint_mode  -name cm_func -sdc_files [list outputs/modten_mapped.sdc]
create_analysis_view    -name view_tt -constraint_mode cm_func -delay_corner dc_tt
set_analysis_view -setup [list view_tt] -hold [list view_tt]
