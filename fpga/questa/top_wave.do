onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -divider {Clock and Reset}
add wave -noupdate /tb_crc_fpga_top/CLOCK_50
add wave -noupdate /tb_crc_fpga_top/dut/clk_10mhz
add wave -noupdate /tb_crc_fpga_top/dut/pll_locked
add wave -noupdate /tb_crc_fpga_top/dut/system_reset
add wave -noupdate -divider {Board Inputs}
add wave -noupdate -radix hexadecimal /tb_crc_fpga_top/SW
add wave -noupdate /tb_crc_fpga_top/KEY
add wave -noupdate -divider {CRC Operation}
add wave -noupdate -radix unsigned /tb_crc_fpga_top/dut/u_demo/mode
add wave -noupdate -radix hexadecimal /tb_crc_fpga_top/dut/u_demo/error_mask
add wave -noupdate /tb_crc_fpga_top/dut/u_demo/core_start
add wave -noupdate /tb_crc_fpga_top/dut/u_demo/core_busy
add wave -noupdate /tb_crc_fpga_top/dut/u_demo/core_done
add wave -noupdate /tb_crc_fpga_top/dut/u_demo/core_error
add wave -noupdate -divider {Board Outputs}
add wave -noupdate {/tb_crc_fpga_top/LEDR[0]}
add wave -noupdate {/tb_crc_fpga_top/LEDR[1]}
add wave -noupdate {/tb_crc_fpga_top/LEDR[2]}
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 0
configure wave -namecolwidth 150
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ps
update
WaveRestoreZoom {0 ps} {46032 ns}
