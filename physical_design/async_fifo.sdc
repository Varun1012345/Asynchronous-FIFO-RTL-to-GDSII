# Clock definitions
create_clock -name wclk -period 20.0 [get_ports wclk]
create_clock -name rclk -period 20.0 [get_ports rclk]

# The two clock domains are asynchronous
set_clock_groups -asynchronous \
    -group [get_clocks wclk] \
    -group [get_clocks rclk]

# Assumed external input delays: 2 ns
set_input_delay 2.0 -clock wclk [get_ports {wrst_n winc wdata[*]}]
set_input_delay 2.0 -clock rclk [get_ports {rrst_n rinc}]

# Assumed external output delays: 2 ns
set_output_delay 2.0 -clock wclk [get_ports wfull]
set_output_delay 2.0 -clock rclk [get_ports {rdata[*] rempty}]
