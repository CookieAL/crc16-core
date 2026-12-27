# Implementasi CRC-16 di Quartus

Project `crc16_fpga` menggunakan top-level `crc_fpga_top` dengan target Cyclone V 5CSEMA5F31C6 pada DE1-SoC. Dokumentasi ini diambil dari Quartus Prime Lite 25.1. Hasilnya berasal dari kompilasi dan simulasi. Pengujian langsung pada board belum dilakukan.

## Alur kerja CRC

![Controller dan datapath](07_rtl_crc_core.png)

Controller mengatur urutan proses. Datapath menyimpan payload 8 bit dan error mask 24 bit. CRC engine yang sama menghitung CRC sebelum dan sesudah error injection.

![Transisi state](11_fsm_state_machine_viewer.png)

Saat menerima start di IDLE, controller masuk ke GENERATE untuk menghitung CRC dari payload. Pada INJECT, frame yang terdiri dari 8 bit payload dan 16 bit CRC di-XOR dengan error mask. Setiap bit mask bernilai 1 membalik bit frame pada posisi yang sama. Pada VERIFY, engine menghitung ulang CRC dari payload hasil injection. COMPARE membandingkan hasilnya dengan bagian CRC dari frame tersebut. DONE menandai akhir proses sebelum controller kembali ke IDLE.

![Feedback pada CRC engine](10_rtl_crc_engine.png)

Register CRC dimulai dari 0xFFFF. Setiap kali enable aktif saat pemrosesan, engine memproses satu bit. Feedback berasal dari XOR antara bit ke-15 register dan bit data. Feedback masuk ke bit 0 dan ikut dalam operasi XOR pada bit 5 dan 12 sesuai polynomial x¹⁶ + x¹² + x⁵ + 1.

## Hasil kompilasi

| Parameter | Hasil |
|---|---|
| ALM | 104 dari 32.070 atau sekitar 0,32% |
| Register | 141 setelah synthesis dan 162 setelah fitting |
| Total Wire Utilization | 0,1% sesuai tampilan Quartus |
| Clock | PLL mengubah 50 MHz menjadi 10 MHz dengan periode 100 ns |
| Distribusi clock | 1 global clock, Spine Clock Region 11, 162 destination nodes |
| I/O | 13 input dan 24 output dengan I/O standard 3.3-V LVTTL |

Quartus memilih One-Hot untuk enam state. Pada tabel encoding, kolom IDLE bernilai 0 saat IDLE dan 1 pada state lain. Karena itu, baris IDLE terbaca 000000.

Fitter mencatat 21 duplikasi untuk mempermudah routing. Rinciannya meliputi 2 register state, 6 bit CRC, 8 bit debounce counter, 3 bit untuk key_previous dan key_stable, serta 2 bit mode. Salinan register ini tidak menambah tahapan FSM.

Pin Planner menunjukkan bahwa Location dan Fitter Location cocok untuk 37 pin. SW menggunakan bank 3A, CLOCK_50 dan KEY menggunakan 3B, sedangkan LEDR menggunakan 4A. HEX0, HEX1, dan HEX2[0] menggunakan 5A. Enam pin HEX2 lainnya menggunakan 5B.

## Indeks gambar dan report


### RTL Viewer

- [01](01_rtl_fpga_top.png) — PLL, reset, dan koneksi I/O
- [02](02_rtl_fpga_demo_full.png) — Rangkaian demo secara keseluruhan
- [03](03_rtl_input_debounce.png) — Synchronizer dan counter untuk debounce
- [04](04_rtl_edge_detection.png) — Deteksi penekanan tombol dari perubahan kondisi stabil
- [05](05_rtl_mode_selection.png) — Pemilihan mode dan error mask
- [06](06_rtl_core_output.png) — Penyimpanan status done dan error untuk LED
- [07](07_rtl_crc_core.png) — Sinyal kontrol dan crc_mismatch
- [08](08_rtl_crc_controller.png) — FSM dan counter bit_index
- [08b](08b_rtl_controller_detail.png) — Detail logika controller
- [09](09_rtl_crc_datapath_full.png) — Jalur data dari input hingga comparator
- [09a](09a_rtl_datapath_input.png) — Register mask dan XOR pada payload
- [09b](09b_rtl_datapath_engine.png) — Pemilihan bit data dan XOR pada bagian CRC
- [09c](09c_rtl_datapath_compare.png) — Perbandingan received_crc dengan hasil perhitungan ulang
- [10](10_rtl_crc_engine.png) — Shift register dan feedback XOR

### FSM dan synthesis

- [11](11_fsm_state_machine_viewer.png) — Transisi dan kondisi setiap state
- [11a](11a_fsm_encoding.png) — Tabel encoding dari Quartus
- [11a](11a_fsm_encoding.txt) — Data encoding dari map report
- [11b](11b_register_optimization.txt) — Register yang digabung atau dihapus selama synthesis

### Technology Map Viewer

- [12](12_technology_map_post_mapping_full.png) — Top-level setelah mapping
- [12a](12a_technology_map_clock_reset.png) — PLL dan tiga tahap reset_sync
- [12b](12b_technology_map_demo_full.png) — Logic cell pada rangkaian demo
- [12c](12c_technology_map_core.png) — Koneksi controller dan datapath setelah mapping
- [12d](12d_technology_map_controller.png) — Register state dan bit_index
- [12e](12e_technology_map_datapath.png) — Register dan logika kombinasi datapath
- [12f](12f_technology_map_engine.png) — Implementasi register CRC
- [13](13_technology_map_post_fitting.png) — Top-level setelah fitting
- [13a](13a_postfit_controller.png) — Duplikasi register VERIFY dan COMPARE
- [13b](13b_postfit_internal_overview.png) — Koneksi internal setelah fitting
- [13c](13c_postfit_comparator.png) — Detail logika pembanding
- [13d](13d_register_duplication.txt) — Daftar duplikasi dari Fitter Report

### Chip Planner dan Resource Property Editor

- [14](14_chip_planner_overview.png) — Tampilan seluruh device
- [14a](14a_chip_planner_logic_placement.png) — Sebaran logic pada LAB
- [14b](14b_chip_planner_color_legend.png) — Skala warna penggunaan resource
- [14c](14c_chip_planner_lab_detail.png) — Lokasi Equal0~2 pada LAB X80 Y6
- [14d](14d_resource_property_editor_alm.png) — Input debounce_count pada LUT Equal0~2
- [14e](14e_crc_engine_register_placement.png) — Area penempatan crc_out[5] di X83 Y7
- [14f](14f_crc_engine_register_detail.png) — Lokasi register crc_out[5] di FF_X83_Y7_N47
- [14g](14g_crc_engine_lut_detail.png) — Node crc_out~9 di LABCELL_X83_Y7_N6 dengan LUT mask ABFF

### Routing

- [15](15_routing_utilization_summary.png) — Persentase penggunaan tiap jenis interconnect
- [15a](15a_total_wire_utilization.png) — Tampilan routing seluruh FPGA
- [15b](15b_routing_utilization_detail.png) — Detail area kanan bawah
- [15c](15c_routing_hotspots_95.png) — Peta Routing Hotspots dengan threshold 95%
- [15d](15d_routing_hotspots_detail.png) — Detail jalur horizontal di bagian bawah FPGA

### Clock dan I/O

- [16a](16a_used_clock_regions.png) — Sumber PLL dan global clock yang digunakan
- [16b](16b_spine_clock_utilization.png) — Satu dari 30 jalur pada Region 11 digunakan
- [16c](16c_clock_details.png) — Satu region digunakan dan 12 region berstatus reserved
- [16d](16d_clock_distribution_detail.png) — Sebaran destination nodes pada Region 11
- [17a](17a_used_pins.png) — Posisi pin dengan filter Assigned
- [17b](17b_io_banks.png) — Pembagian 13 bank pada device
- [17c](17c_pin_planner.png) — Lokasi, arah, bank, dan I/O standard tiap pin
