# ####################################################################

#  Created by Genus(TM) Synthesis Solution 25.10-p002_1 on Thu Dec 24 20:59:50 IST 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000fF
set_units -time 1000ps

# Set the current design
current_design modten

create_clock -name "clk" -period 10.0 -waveform {0.0 5.0} [get_ports clk]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks clk] -add_delay 2.0 [get_ports nrst]
set_output_delay -clock [get_clocks clk] -add_delay 2.0 [get_ports {count[3]}]
set_output_delay -clock [get_clocks clk] -add_delay 2.0 [get_ports {count[2]}]
set_output_delay -clock [get_clocks clk] -add_delay 2.0 [get_ports {count[1]}]
set_output_delay -clock [get_clocks clk] -add_delay 2.0 [get_ports {count[0]}]
set_wire_load_mode "top"
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold 0.25 [get_clocks clk]
