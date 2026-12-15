set run "librelane/runs/CRC_160_BUFFEROPT"

set lib [file join \
    $::env(PDK_LIB) \
    sky130_fd_sc_hd__tt_025C_1v80.lib]

read_liberty $lib

set odb_files [glob -nocomplain \
    $run/final/odb/*.odb]

if {[llength $odb_files] != 1} {
    error "Expected exactly one final ODB file"
}

read_db [lindex $odb_files 0]

puts "\n===== VPWR CONNECTIVITY ====="

check_power_grid -net VPWR

puts "\n===== VGND CONNECTIVITY ====="

check_power_grid -net VGND

puts "\n===== POWER GRID CHECK COMPLETE ====="
