create_clock -name clk -period 20.000 [get_ports {clk}]
derive_clock_uncertainty
set_input_delay  -clock clk 2.000 [get_ports {rx_data[*] rx_valid frame_err}]
set_output_delay -clock clk 2.000 [get_ports {en period[*] duty[*] cmd_ok cmd_err}]
set_false_path -from [get_ports {rst_n}]
