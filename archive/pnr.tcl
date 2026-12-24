set PDK_DIR "$::env(HOME)/.ciel/ciel/sky130/versions"
set TLEF_MATCHES [concat \
  [glob -nocomplain "$PDK_DIR/*/sky130A/libs.ref/sky130_fd_sc_hd/techlef/sky130_fd_sc_hd__nom.tlef"] \
  [glob -nocomplain "$PDK_DIR/*/sky130A/libs.ref/sky130_fd_sc_hd/techlef/sky130_fd_sc_hd.tlef"] \
]
set TLEF    [lindex $TLEF_MATCHES 0]
set LEF     [lindex [glob "$PDK_DIR/*/sky130A/libs.ref/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef"] 0]
set STD_GDS [lindex [glob "$PDK_DIR/*/sky130A/libs.ref/sky130_fd_sc_hd/gds/sky130_fd_sc_hd.gds"] 0]

# 1. Initialize Design
read_mmmc scripts/mmmc.tcl
read_physical -lefs [list $TLEF $LEF]
read_netlist outputs/modten_netlist.v -top modten
init_design

# 2. Global Power/Ground Connections (SKY130 uses VPWR/VPB and VGND/VNB)
connect_global_net VPWR -type pg_pin -pin_base_name VPWR -inst_base_name *
connect_global_net VPWR -type pg_pin -pin_base_name VPB  -inst_base_name *
connect_global_net VGND -type pg_pin -pin_base_name VGND -inst_base_name *
connect_global_net VGND -type pg_pin -pin_base_name VNB  -inst_base_name *

# 3. Floorplan (30x30 um core, 12 um margins) + Well Taps
create_floorplan -site unithd -core_size 30 30 12 12 12 12
add_well_taps -cell sky130_fd_sc_hd__tapvpwrvgnd_1 -cell_interval 13

# 4. Power Rings & Standard-Cell Rails
add_rings -nets {VPWR VGND} -type core_rings \
  -layer {top met5 bottom met5 left met4 right met4} \
  -width 1.6 -spacing 1.6
route_special -connect core_pin -nets {VPWR VGND}

# 5. Placement & Pre-CTS Optimization
place_opt_design

# 6. Clock Tree Synthesis (CCOpt) & Post-CTS Optimization
ccopt_design
opt_design -post_cts

# 7. Detailed Routing (NanoRoute) & Post-Route Optimization
route_design
opt_design -post_route

# 8. Physical Filler Cells
add_fillers -base_cells { \
  sky130_fd_sc_hd__fill_8 \
  sky130_fd_sc_hd__fill_4 \
  sky130_fd_sc_hd__fill_2 \
  sky130_fd_sc_hd__fill_1 \
}

# 9. Verification & Final Export
check_drc          > reports/innovus_drc.rpt
check_connectivity > reports/innovus_conn.rpt
report_timing      > reports/innovus_timing.rpt
write_db outputs/modten_final.db
write_netlist outputs/modten_final.v
write_def outputs/modten_final.def
write_stream outputs/modten.gds -merge [list $STD_GDS] -units 1000
