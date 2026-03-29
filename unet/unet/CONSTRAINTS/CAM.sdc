# Define clock with a period of 10 ns (100 MHz clock)
create_clock -period 10 [get_pins clk]

# Create a power group for the clock tree
create_power_group -name "clock_tree" -clock [get_clocks clk]

# Input and Output Delays
set_input_delay 2 -clock [get_clocks clk] [get_pins addr_in]
set_input_delay 2 -clock [get_clocks clk] [get_pins BSL]
set_output_delay 2 -clock [get_clocks clk] [get_pins addr_out]

# Setup and hold constraints for pipeline registers
set_input_delay 2 -clock [get_clocks clk] [get_pins upper_reg]
set_output_delay 2 -clock [get_clocks clk] [get_pins lower_out]
set_multicycle_path 2 -from [get_pins upper_reg] -to [get_pins lower_out]

# Constraints for the `priority_encoder` module
set_input_delay 2 -clock [get_clocks clk] [get_pins ML]
set_output_delay 2 -clock [get_clocks clk] [get_pins addr]

# False path constraint between addr_in and addr_out
set_false_path -from [get_pins addr_in] -to [get_pins addr_out]

# Define exclusive clock groups (if needed)
set_clock_groups -exclusive [get_clocks clk]

# Estimate clock tree power
set_clock_tree_power -clock [get_clocks clk] -estimation_method "default"

