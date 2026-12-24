create_clock -name clk -period 10.0 -waveform {0 5} [get_ports clk]
set_clock_uncertainty 0.25 [get_clocks clk]

# Exclude clk itself from set_input_delay
set data_inputs [remove_from_collection [all_inputs] [get_ports clk]]
set_input_delay  2.0 -clock clk $data_inputs
set_output_delay 2.0 -clock clk [all_outputs]
