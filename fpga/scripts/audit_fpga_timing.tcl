package require ::quartus::project
package require ::quartus::sta

project_open crc16_fpga -revision crc_fpga_top

create_timing_netlist
read_sdc
update_timing_netlist

set out "../reports/final"

file mkdir $out

report_clocks -file "$out/clocks.rpt"

report_sdc -file "$out/applied_sdc.rpt"

report_sdc -ignored -file "$out/ignored_sdc.rpt"

report_exceptions -setup -detail full_path \
    -file "$out/setup_exceptions.rpt"

report_exceptions -hold -detail full_path \
    -file "$out/hold_exceptions.rpt"

# Inspect matched synchronizer registers
foreach pattern {
    *u_demo*sw_meta*
    *u_demo*sw_sync*
    *u_demo*key_meta*
    *u_demo*key_sync*
    *reset_sync*
} {
    set regs [get_registers $pattern]

    puts "\n===== $pattern ====="
    puts "Matched registers: [get_collection_size $regs]"

    foreach_in_collection reg $regs {
        puts [get_object_info -name $reg]
    }
}

# Verify internal register-to-register timing
report_timing -setup \
    -from [all_registers] \
    -to [all_registers] \
    -npaths 5 \
    -detail full_path \
    -file "$out/internal_setup_paths.rpt"

report_timing -hold \
    -from [all_registers] \
    -to [all_registers] \
    -npaths 5 \
    -detail full_path \
    -file "$out/internal_hold_paths.rpt"

delete_timing_netlist
project_close

puts "FPGA TIMING AUDIT COMPLETE"
