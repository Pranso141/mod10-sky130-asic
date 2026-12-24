if {![info exists ::env(SKY130A)]} {error "Set SKY130A to the installed sky130A path"}
set HD [file join $::env(SKY130A) libs.ref sky130_fd_sc_hd]
set LIB_FILE [file join $HD lib sky130_fd_sc_hd__tt_025C_1v80.lib]
set TLEF [file join $HD techlef sky130_fd_sc_hd__nom.tlef]
set LEF [file join $HD lef sky130_fd_sc_hd.lef]
set STD_GDS [file join $HD gds sky130_fd_sc_hd.gds]
if {![file readable $LIB_FILE]} {error "Missing $LIB_FILE"}
