# CRC-16 DESim Demonstration

Demonstrasi interaktif CRC-16/IBM-3740 menggunakan DESim sebagai virtual board DE1-SoC dan Questa Altera Starter FPGA Edition 2025.2 sebagai simulation engine. Pengujian dilakukan pada 29 Desember 2026.

## Integrasi

```mermaid
flowchart TD
    A[DESim GUI] <-->|VPI| B[tb/tb.v]
    B --> C[top.sv]
    C --> D[crc_fpga_demo.sv]
    D --> E[crc_core.sv]
    E --> F[crc_controller.sv]
    E --> G[crc_datapath.sv]
    G --> H[crc_engine.sv]
```

Adapter `top.sv` menghubungkan interface DESim dengan modul `crc_fpga_demo.sv` dan empat modul portable RTL pada `src/`. Clock virtual 50 MHz dibagi menjadi 10 MHz dengan duty cycle 40%. Parameter debounce untuk DESim adalah 3 clock cycles agar tombol virtual responsif. Desain FPGA asli tetap menggunakan PLL vendor dan debounce 100.000 cycles. Integrasi ini tidak mengubah core RTL, desain Quartus, maupun konfigurasi LibreLane.

## Pengoperasian

Buka folder `fpga/desim` melalui Open Project, pilih Compile Testbench, lalu Start Simulation. Setelah simulator terhubung, lakukan reset melalui KEY0. Tombol pada GUI bekerja sebagai checkbox active-low: uncheck untuk menekan, tunggu sekitar satu detik, lalu check kembali untuk melepas. Atur payload dan mode sebelum menjalankan transaksi dengan KEY1.

| Interface | Fungsi |
|---|---|
| SW[7:0] | Payload 8-bit |
| SW[9:8] | Tidak digunakan |
| KEY0 | Reset active-low |
| KEY1 | Start |
| KEY2 | Previous mode |
| KEY3 | Next mode |
| LEDR0 | Busy |
| LEDR1 | Done, retained |
| LEDR2 | Error, retained |
| HEX1:HEX0 | Payload |
| HEX2 | Error mode |
| HEX5:HEX3 | Tidak digunakan |

Indikator Done dan Error menyimpan hasil transaksi terakhir sampai transaksi berikutnya atau reset. Jalankan KEY1 setiap kali mengganti mode agar hasil LED sesuai dengan mode yang sedang diuji. Busy dapat berlangsung terlalu singkat untuk diamati secara langsung melalui GUI.

## Hasil pengujian interaktif

Payload referensi `0xA5` dimasukkan melalui SW7, SW5, SW2, dan SW0. CRC referensi berdasarkan golden model adalah `0x04BF`, dengan transmitted frame `0xA504BF`. Nilai CRC dan frame internal tidak ditampilkan pada GUI DESim.

| Mode | Skenario | Error mask | Received frame referensi | Expected LEDR[2:0] | Observed LEDR[2:0] | Display | Hasil |
|---|---|---|---|---|---|---|---|
| 0 | Clean frame | `000000` | `A504BF` | `010` | `010` | `0A5` | PASS |
| 1 | Single payload bit error | `010000` | `A404BF` | `110` | `110` | `1A5` | PASS |
| 2 | Single CRC bit error | `000001` | `A504BE` | `110` | `110` | `2A5` | PASS |
| 3 | Double-bit error | `010001` | `A404BE` | `110` | `110` | `3A5` | PASS |
| 4 | 16-bit burst error | `00FFFF` | `A5FB40` | `110` | `110` | `4A5` | PASS |
| 5 | Undetectable error pattern | `011021` | `A4149E` | `010` | `010` | `5A5` | PASS |

Keenam skenario menghasilkan tampilan mode, payload, dan indikator LED yang sesuai dengan expected result berdasarkan screenshot setelah transaksi. Pada mode 5, error mask merupakan generator polynomial lengkap sehingga received frame menjadi codeword valid yang berbeda. Error = 0 pada mode ini adalah hasil yang diharapkan, bukan kegagalan implementasi CRC.

### Pengujian kontrol tambahan

| Skenario | Expected result | Status |
|---|---|---|
| Next-mode wraparound | Mode 5 kembali ke mode 0 | PASS |
| Previous-mode wraparound | Mode 0 kembali ke mode 5 | PASS |
| Reset | Mode 0, Done dan Error OFF | PASS |

Status tiga pengujian kontrol tambahan berdasarkan konfirmasi operator. Screenshot enam mode dapat disimpan di `evidence/`.

## Batasan pengujian

DESim memverifikasi pengoperasian interaktif dan output yang terlihat pada virtual board. Pengujian ini tidak memvalidasi PLL fisik, pin assignment, timing hardware, maupun nilai internal CRC secara langsung. Hasil ini melengkapi self-checking testbench dan laporan Quartus, tetapi bukan bukti pengujian pada board FPGA fisik. Penggunaan DESim sebagai pengganti live FPGA demo mengikuti persetujuan dosen.

## Referensi

- FPGAcademy, *Using the DESim Application with System Verilog Designs*.
- [FPGAcademy DESim](https://github.com/fpgacademy/DESim). `tb/tb.v` dan `sim/run_sim.bat` menggunakan template SW_HEX. Lihat `LICENSE-DESim.txt` untuk lisensi template.
