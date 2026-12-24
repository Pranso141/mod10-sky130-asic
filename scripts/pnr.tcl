# Reconstructed from the interactive run. Review diagnostics before relying on exports.
source scripts/pdk.tcl
foreach f [list $TLEF $LEF $STD_GDS outputs/modten_netlist.v outputs/modten_mapped.sdc] {
    if {![file readable $f]} {error "Missing $f"}
}
set_db init_power_nets VPWR
set_db init_ground_nets VGND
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
create_floorplan -site [get_db sites unithd] -core_size 30 30 12 12 12 12
add_well_taps -cell sky130_fd_sc_hd__tapvpwrvgnd_1 -cell_interval 13

# 4. Power Rings & Standard-Cell Rails
add_rings -nets {VPWR VGND} -type core_rings \
  -layer {top met5 bottom met5 left met4 right met4} \
  -width 1.6 -spacing 1.6
route_special -connect core_pin -nets {VPWR VGND}

set_db design_bottom_routing_layer met1
edit_pin -pin {clk nrst} -layer met3 -side LEFT -spread_type center \
  -spacing 4 -unit micron -snap track -fix_overlap
edit_pin -pin {count[0] count[1] count[2] count[3]} -layer met3 -side RIGHT \
  -spread_type center -spacing 4 -unit micron -snap track -fix_overlap
place_opt_design
clock_opt_design
route_design
# No post-route SI optimization until OCV is configured.
add_fillers -base_cells {
  sky130_fd_sc_hd__fill_8 sky130_fd_sc_hd__fill_4
  sky130_fd_sc_hd__fill_2 sky130_fd_sc_hd__fill_1
}
check_drc > reports/innovus_drc.rpt
check_connectivity -type regular > reports/regular.rpt
check_connectivity > reports/all_nets.rpt
report_timing -max_paths 5 > reports/innovus_timing.rpt
write_db outputs/modten_final.db
write_netlist outputs/modten_final.v
write_def outputs/modten_final.def
write_stream outputs/modten.gds -map_file scripts/sky130_innovus.map \
  -merge [list $STD_GDS] -unit 1000 -mode all -report_file reports/stream_out.rpt
puts "Review all-net connectivity, DRC, timing and stream warnings before use."
