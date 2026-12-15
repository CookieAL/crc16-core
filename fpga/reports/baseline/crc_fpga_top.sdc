# DE1-SoC reference clock
# Frequency: 50 MHz
# Period: 20 ns

create_clock -name CLOCK_50 \
    -period 20.000 \
    [get_ports {CLOCK_50}]

# Derive the PLL-generated 10 MHz clock

derive_pll_clocks

# Apply clock uncertainty

derive_clock_uncertainty
