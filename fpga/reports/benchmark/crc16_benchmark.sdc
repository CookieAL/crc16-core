# CRC-16 standalone FPGA benchmark

create_clock -name clk \
    -period 100.000 \
    [get_ports {clk}]

# Match the ASIC benchmark's external timing assumptions

set_input_delay \
    -clock [get_clocks {clk}] \
    20.000 \
    [get_ports {rst start data_in[*] error_mask[*]}]

set_output_delay \
    -clock [get_clocks {clk}] \
    20.000 \
    [get_ports {busy done error}]

derive_clock_uncertainty
