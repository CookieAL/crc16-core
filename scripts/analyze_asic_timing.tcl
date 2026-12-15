# CRC-16 post-route timing analysis

set root [file normalize \
    [file join [file dirname [info script]] ..]]

set run [file join \
    $root librelane runs CRC_160_BUFFEROPT]

set final_dir [file join $run final]

set pdk_lib $::env(PDK_LIB)
set process_corner $::env(PROCESS_CORNER)
set rc_corner $::env(RC_CORNER)

set liberty_file [file join \
    $pdk_lib \
    "sky130_fd_sc_hd__${process_corner}.lib"]

set netlist_file [file join \
    $final_dir nl crc_core.nl.v]

set sdc_file [file join \
    $final_dir sdc crc_core.sdc]

set spef_file [file join \
    $final_dir spef $rc_corner \
    "crc_core.${rc_corner}.spef"]

puts "=============================================="
puts "CRC-16 ASIC POST-ROUTE TIMING ANALYSIS"
puts "=============================================="
puts "Process corner: $process_corner"
puts "RC corner:      $rc_corner"
puts "Liberty:        $liberty_file"
puts "Netlist:        $netlist_file"
puts "SDC:            $sdc_file"
puts "SPEF:           $spef_file"

# Verify all required input files.

foreach path [list \
    $liberty_file \
    $netlist_file \
    $sdc_file \
    $spef_file] {

    if {![file exists $path]} {
        error "Required file not found: $path"
    }
}

# Load technology characterization.

read_liberty $liberty_file

# Load the implemented design.

read_verilog $netlist_file
link_design crc_core

# Load timing constraints and routed parasitics.

read_sdc $sdc_file
read_spef $spef_file

# Analyze the actual implemented clock network.

set_propagated_clock [all_clocks]

puts "\n===== CLOCK PROPERTIES ====="

report_clock_properties

puts "\n===== REGISTER COUNT ====="

set regs [all_registers]

puts "Detected registers: [llength $regs]"

if {[llength $regs] == 0} {
    error "No registers detected"
}

puts "\n===== TIMING CONSTRAINT CHECK ====="

check_setup -verbose

puts "\n===== OVERALL SETUP PATH ====="

report_checks \
    -path_delay max \
    -format full_clock_expanded \
    -fields {slew fanout net} \
    -digits 6

puts "\n===== REGISTER-TO-REGISTER SETUP ====="

report_checks \
    -from $regs \
    -to $regs \
    -path_delay max \
    -format full_clock_expanded \
    -fields {slew fanout net} \
    -digits 6

puts "\n===== REGISTER-TO-REGISTER HOLD ====="

report_checks \
    -from $regs \
    -to $regs \
    -path_delay min \
    -format full_clock_expanded \
    -fields {slew fanout net} \
    -digits 6

puts "\n===== MINIMUM CLOCK PERIOD AND FMAX ====="

report_clock_min_period

puts "\n===== ELECTRICAL VIOLATIONS ====="

report_check_types \
    -max_slew \
    -max_cap \
    -max_fanout \
    -violators

puts "\n===== PARASITIC ANNOTATION ====="

report_parasitic_annotation \
    -report_unannotated

puts "\n===== ANALYSIS COMPLETE ====="
