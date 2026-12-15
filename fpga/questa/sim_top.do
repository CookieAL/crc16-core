# Complete FPGA system simulation

transcript file ../reports/top_questa.log

# Configure generated PLL simulation script
set QSYS_SIMDIR [file normalize ../quartus/ip/crc_pll_sim]

set QUARTUS_INSTALL_DIR "C:/altera_lite/25.1std/quartus/"

set TOP_LEVEL_NAME "work.tb_crc_fpga_top"

source $QSYS_SIMDIR/mentor/msim_setup.tcl

# Prepare device libraries and PLL model
dev_com
com

# Compile original RTL
vlog -sv ../../src/crc_engine.sv
vlog -sv ../../src/crc_datapath.sv
vlog -sv ../../src/crc_controller.sv
vlog -sv ../../src/crc_core.sv

# Compile FPGA wrappers and testbench
vlog -sv ../rtl/crc_fpga_demo.sv
vlog -sv ../rtl/crc_fpga_top.sv
vlog -sv ../../tb/tb_crc_fpga_top.sv

# Elaborate with signal visibility
set USER_DEFINED_ELAB_OPTIONS "-onfinish stop"

elab_debug

# Clock generation
add wave -divider "Clock and Reset"
add wave sim:/tb_crc_fpga_top/CLOCK_50
add wave sim:/tb_crc_fpga_top/dut/clk_10mhz
add wave sim:/tb_crc_fpga_top/dut/pll_locked
add wave sim:/tb_crc_fpga_top/dut/system_reset

# Physical inputs
add wave -divider "Board Inputs"
add wave -radix hexadecimal sim:/tb_crc_fpga_top/SW
add wave sim:/tb_crc_fpga_top/KEY

# CRC operation
add wave -divider "CRC Operation"
add wave -radix unsigned sim:/tb_crc_fpga_top/dut/u_demo/mode
add wave -radix hexadecimal sim:/tb_crc_fpga_top/dut/u_demo/error_mask
add wave sim:/tb_crc_fpga_top/dut/u_demo/core_start
add wave sim:/tb_crc_fpga_top/dut/u_demo/core_busy
add wave sim:/tb_crc_fpga_top/dut/u_demo/core_done
add wave sim:/tb_crc_fpga_top/dut/u_demo/core_error

# Physical outputs
add wave -divider "Board Outputs"
add wave {sim:/tb_crc_fpga_top/LEDR[0]}
add wave {sim:/tb_crc_fpga_top/LEDR[1]}
add wave {sim:/tb_crc_fpga_top/LEDR[2]}

run -all

wave zoom full
