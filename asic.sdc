create_clock -name clk -period 81.380 [get_ports clk]
set_clock_uncertainty 0.25 [get_clocks clk]

set_input_delay 16.276 -clock clk [get_ports {rst_n start a[*] b[*]}]
set_output_delay 16.276 -clock clk [get_ports {done p[*]}]

set_input_transition 0.15 [all_inputs]
