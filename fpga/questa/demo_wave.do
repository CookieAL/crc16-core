onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -divider {Physical Inputs}
add wave -noupdate /tb_crc_fpga_demo/clk
add wave -noupdate /tb_crc_fpga_demo/rst
add wave -noupdate -radix hexadecimal /tb_crc_fpga_demo/sw
add wave -noupdate /tb_crc_fpga_demo/key_n
add wave -noupdate -divider {FPGA Wrapper}
add wave -noupdate -radix unsigned /tb_crc_fpga_demo/dut/mode
add wave -noupdate -radix hexadecimal /tb_crc_fpga_demo/dut/error_mask
add wave -noupdate /tb_crc_fpga_demo/dut/key_pressed
add wave -noupdate -divider {CRC Core}
add wave -noupdate /tb_crc_fpga_demo/dut/core_start
add wave -noupdate /tb_crc_fpga_demo/dut/core_busy
add wave -noupdate /tb_crc_fpga_demo/dut/core_done
add wave -noupdate /tb_crc_fpga_demo/dut/core_error
add wave -noupdate -divider {Board Outputs}
add wave -noupdate {/tb_crc_fpga_demo/dut/led[0]}
add wave -noupdate {/tb_crc_fpga_demo/dut/led[1]}
add wave -noupdate {/tb_crc_fpga_demo/dut/led[2]}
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
WaveRestoreZoom {0 ps} {58905 ns}
