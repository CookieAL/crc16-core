set_global_assignment -entity "crc_pll" -library "lib_crc_pll" -name IP_TOOL_NAME "altera_pll"
set_global_assignment -entity "crc_pll" -library "lib_crc_pll" -name IP_TOOL_VERSION "25.1"
set_global_assignment -entity "crc_pll" -library "lib_crc_pll" -name IP_TOOL_ENV "mwpim"
set_global_assignment -library "lib_crc_pll" -name SPD_FILE [file join $::quartus(sip_path) "crc_pll.spd"]

set_global_assignment -library "lib_crc_pll" -name MISC_FILE [file join $::quartus(sip_path) "crc_pll_sim/crc_pll.vo"]
