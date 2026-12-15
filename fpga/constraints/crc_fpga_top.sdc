# Primary reference clock: 50 MHz
create_clock -name CLOCK_50 \
    -period 20.000 \
    [get_ports {CLOCK_50}]

# Generated PLL clock: 10 MHz
derive_pll_clocks
derive_clock_uncertainty

# Asynchronous payload switches
set sw_inputs [get_ports {SW[*]}]
set sw_first_stage [get_registers {*u_demo*sw_meta*}]

# Asynchronous command buttons
set key_inputs [get_ports {KEY[1] KEY[2] KEY[3]}]
set key_first_stage [get_registers {*u_demo*key_meta*}]

# Prevent silently applying empty exceptions
if {[get_collection_size $sw_first_stage] == 0} {
    error "Switch synchronizer registers not found"
}

if {[get_collection_size $key_first_stage] == 0} {
    error "Button synchronizer registers not found"
}

# Exceptions limited to first synchronizer stages
set_false_path -from $sw_inputs -to $sw_first_stage
set_false_path -from $key_inputs -to $key_first_stage

# External asynchronous reset button
set_false_path -from [get_ports {KEY[0]}]

# Human-observed outputs with no receiving clock
set_false_path -to [get_ports {LEDR[*]}]
set_false_path -to [get_ports {HEX0[*]}]
set_false_path -to [get_ports {HEX1[*]}]
set_false_path -to [get_ports {HEX2[*]}]
