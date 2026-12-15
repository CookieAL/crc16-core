package require ::quartus::project
package require ::quartus::sta

project_open crc16_benchmark

create_timing_netlist
read_sdc
update_timing_netlist

set out "../reports/benchmark"

file mkdir $out

foreach model {slow fast} {
    foreach temperature {85 0} {

        set corner "${model}_${temperature}C"

        puts "\n===== CORNER: $corner ====="

        set_operating_conditions \
            -model $model \
            -temperature $temperature \
            -voltage 1100

        update_timing_netlist

        report_timing -setup \
            -from [all_registers] \
            -to [all_registers] \
            -npaths 5 \
            -detail full_path \
            -file "$out/${corner}_internal_setup.rpt"

        report_timing -hold \
            -from [all_registers] \
            -to [all_registers] \
            -npaths 5 \
            -detail full_path \
            -file "$out/${corner}_internal_hold.rpt"
    }
}

report_sdc -file "$out/applied_sdc.rpt"

report_sdc -ignored -file "$out/ignored_sdc.rpt"

delete_timing_netlist
project_close

puts "STANDALONE CRC TIMING ANALYSIS COMPLETE"
