# Sistem Deteksi dan Pemantauan Aset

Repository pengembangan software untuk proyek Tugas Akhir sistem deteksi aset pada area indoor dan outdoor bersama PT Toyota Motor Manufacturing Indonesia (TMMIN).

Software mencakup dashboard, peta lokasi aset, database, backend, frontend, pengelolaan peminjaman, pemeriksaan otorisasi, dan notifikasi kondisi perangkat.

> **Status: tahap pengembangan prototipe.** Fitur di bawah merupakan target pengerjaan, bukan daftar fitur yang sudah selesai. Gunakan dummy data dan placeholder untuk bagian yang belum disepakati. Semua nilai demo bersifat sementara dan bukan spesifikasi final mitra.

## Tujuan

- Menampilkan daftar aset beserta lokasi umum dan kondisi terakhirnya.
- Menampilkan posisi aset pada peta atau floor plan ketika pengguna membuka detail aset.
- Menghubungkan peminjaman dengan pengguna, zona penggunaan, jalur transit, dan periode yang telah disetujui.
- Mendeteksi perpindahan yang tidak sesuai izin berdasarkan data yang tersedia.
- Menampilkan persentase baterai, status komunikasi, dan notifikasi.
- Menyimpan riwayat peminjaman, lokasi, perubahan izin, serta kejadian penting.

## Ruang Lingkup Awal

Pengembangan dimulai menggunakan satu aset dummy dan satu tag. Struktur database dan dashboard tetap menyediakan daftar aset. Pengujian software dapat berjalan menggunakan simulator sebelum perangkat fisik tersedia.

| Item | Implementasi awal |
| --- | --- |
| Nomor aset | `AST-DEMO-001` |
| ID tag | `TAG-DEMO-001` |
| Badge peminjam | `BADGE-DEMO-001`, untuk simulasi pendampingan |
| Peta | Floor plan dummy |
| Zona | Zona A, Transit, Zona B, dan Zona C |
| Lokasi awal | Zona A |
| Tujuan penggunaan demo | Zona B melalui Transit |
| Zona terlarang demo | Zona C |
| Metode positioning | `[TBD: disepakati dengan tim hardware]` |
| Deployment | `[TBD: alamat dan lingkungan server pengujian]` |

Nomor aset merupakan identitas aset yang sudah tersedia. ID tag merupakan identitas perangkat yang dipasang pada aset. Keduanya harus disimpan terpisah agar penggantian tag tidak menghapus riwayat aset.

## Arahan Pengerjaan

1. Bangun alur yang dapat didemonstrasikan menggunakan dummy data terlebih dahulu.
2. Tandai mode simulasi secara jelas dengan label `DEMO`.
3. Pisahkan simulator dari adapter perangkat asli.
4. Tempatkan nilai sementara dalam konfigurasi agar mudah diganti.
5. Catat keputusan yang belum final pada daftar keputusan terbuka.
6. Gunakan milestone dan kriteria selesai untuk review bersama PM.
7. Jangan menunggu format hardware final untuk mengerjakan database, workflow, dan tampilan.

## Peran Pengguna

| Peran | Akses utama |
| --- | --- |
| Peminjam | Mengajukan peminjaman dan melihat permintaan miliknya |
| Approver | Meninjau, menyetujui, atau menolak permintaan serta menetapkan batas izin |
| Admin | Mengelola aset, perangkat, pengguna, zona, dan konfigurasi |

Backend wajib memeriksa hak akses. Menyembunyikan tombol pada frontend saja tidak cukup. Peminjam tidak dapat menyetujui permintaan sendiri atau mengubah zona yang telah disetujui.

## Alur Peminjaman

1. Peminjam memilih aset dan mengisi tujuan, zona yang diminta, serta waktu penggunaan.
2. Approver meninjau permintaan dan menetapkan zona penggunaan, jalur transit, serta periode izin.
3. Pengambilan diverifikasi untuk mengaktifkan sesi peminjaman.
4. Sistem memeriksa data lokasi dan event perpindahan terhadap sesi yang aktif.
5. Sistem menampilkan peringatan jika terdeteksi pelanggaran atau gangguan pemantauan.
6. Pengembalian diverifikasi sebelum sesi ditutup.

Status awal yang digunakan:

- `requested`: menunggu keputusan.
- `approved`: disetujui, belum diambil.
- `rejected`: ditolak.
- `active`: aset sudah diambil.
- `returned`: pengembalian telah diverifikasi dan sesi selesai.
- `cancelled`: dibatalkan sesuai kewenangan.

`overdue` merupakan kondisi sesi aktif yang melewati batas waktu. Kondisi ini tidak otomatis menutup sesi. Permintaan yang telah melewati periode izin tidak boleh mengaktifkan pengambilan baru. Masuk kembali ke zona penyimpanan juga tidak otomatis menyelesaikan pengembalian.

Aturan pembatalan, pencabutan izin, dan perubahan izin saat sesi aktif: `[TBD]`.

## Pemeriksaan Otorisasi

| Kondisi | Hasil yang diharapkan |
| --- | --- |
| Perpindahan sesuai sesi, waktu, dan zona yang disetujui | Penggunaan diizinkan |
| Perpindahan tanpa sesi yang sah | Alert perpindahan tanpa otorisasi |
| Masuk zona di luar izin | Alert pelanggaran zona |
| Melewati waktu peminjaman | Alert overdue |
| Data posisi tidak tersedia atau kedaluwarsa | Status lokasi tidak dapat diverifikasi |
| Tag berhenti melapor | Alert perangkat tidak melapor dan tampilan last-known location |

Gunakan konfirmasi waktu atau beberapa pengukuran sebelum menetapkan pelanggaran batas zona. Metode konfirmasi dan threshold final: `[TBD]`.

### Pendampingan Pengguna

Pemeriksaan kedekatan aset dengan peminjam dimulai sebagai simulasi. Hubungkan badge dengan pengguna dan sesi peminjaman. Mekanisme pengukuran jarak atau posisi badge menunggu kesepakatan tim hardware.

- Gunakan data aset dan badge yang masih baru serta memiliki waktu pengukuran yang sesuai.
- Berikan alert jika jarak melewati batas selama durasi konfirmasi.
- Jika data badge hilang, tampilkan **pendampingan tidak dapat diverifikasi**.
- Kedekatan badge menunjukkan kedekatan credential yang ditugaskan, bukan bukti pasti identitas orang yang mengenakannya.

Login dan catatan peminjaman saja belum membuktikan bahwa peminjam terus berada bersama aset.

## Modul Software

| Modul | Tanggung jawab |
| --- | --- |
| Database | Menyimpan aset, pengguna, izin, tracking, kondisi perangkat, dan audit log |
| Backend | Memvalidasi data, memeriksa akses, menjalankan workflow dan aturan otorisasi |
| Frontend | Menampilkan dashboard, formulir, detail aset, riwayat, dan notifikasi |
| Peta | Menampilkan marker, zona, izin aktif, serta waktu pengukuran terakhir |
| Simulator | Menghasilkan skenario dummy yang dapat diulang |
| Adapter hardware | Mengubah data perangkat menjadi format internal aplikasi |

## Rancangan Database Awal

Nama tabel berikut merupakan rancangan sementara dan dapat disesuaikan sebelum migrasi final.

| Tabel | Isi utama |
| --- | --- |
| `users` | Identitas akun dan peran |
| `assets` | Nomor aset, nama, deskripsi, dan status |
| `devices` | Identitas dan jenis perangkat |
| `asset_tag_assignments` | Riwayat pemasangan tag pada aset |
| `badge_assignments` | Hubungan badge dengan pengguna atau sesi |
| `zones` | Nama, batas area, dan referensi peta |
| `borrowing_requests` | Aset, peminjam, periode, status, approval, dan verifikasi serah terima |
| `request_zones` | Zona penggunaan dan transit yang disetujui |
| `tracking_records` | Riwayat pengukuran posisi |
| `device_health` | Baterai, heartbeat, dan kondisi perangkat |
| `alerts` | Jenis kejadian, status, waktu, dan tindak lanjut |
| `audit_logs` | Aktor, tindakan, waktu, dan perubahan penting |

Terapkan relasi yang sesuai dan keunikan nomor aset. Data yang memiliki histori dinonaktifkan tanpa menghapus catatan terkait. Cegah satu aset memiliki sesi peminjaman aktif yang bertabrakan.

## Format Data Sementara

Payload berikut hanya contoh internal untuk simulator. Format API, nama field, sistem koordinat, dan metode komunikasi final masih perlu disepakati.

```json
{
  "event_id": "EVT-DEMO-0001",
  "source": "simulator",
  "tag_id": "TAG-DEMO-001",
  "measured_at": "2026-10-22T10:00:00+07:00",
  "position": {
    "map_id": "MAP-DEMO-001",
    "x": 2.5,
    "y": 4.0,
    "unit": "m"
  },
  "reported_zone": "ZONE-A",
  "battery_percent": 96,
  "motion_detected": false,
  "status": "online"
}
```

Ketentuan pengolahan data:

- Cocokkan `tag_id` dengan pemasangan tag yang berlaku.
- Simpan waktu pengukuran dan waktu diterima server secara terpisah.
- Tangani duplikasi melalui identitas event atau mekanisme setara.
- Simpan data terlambat ke histori tanpa mengganti posisi terbaru.
- Validasi persentase baterai dalam rentang 0-100. Nilai tidak tersedia ditampilkan sebagai tidak diketahui.
- Jangan menganggap heartbeat sebagai pengukuran posisi baru.
- Gunakan posisi dan batas zona untuk pemeriksaan zona ketika tersedia. `reported_zone` merupakan input tambahan yang sumbernya perlu diverifikasi.
- Definisi origin, orientasi sumbu, dan transformasi ke floor plan: `[TBD]`.

## Dashboard dan Peta

Dashboard minimal menampilkan:

- Nomor dan nama aset.
- Lokasi umum atau zona terakhir.
- Status peminjaman dan izin.
- Persentase baterai.
- Status komunikasi.
- Waktu pengukuran terakhir.
- Pencarian dan filter sederhana.

Ketika aset diklik, tampilkan pop-up atau halaman detail berisi marker posisi, batas zona, zona yang diizinkan, detail sesi, dan riwayat.

Sediakan kondisi `loading`, data kosong, error, dan data kedaluwarsa. Tombol **Perbarui lokasi** harus menampilkan proses menunggu, berhasil, atau timeout. Data lama tetap diberi timestamp dan tidak ditampilkan seolah-olah merupakan posisi baru.

## Notifikasi

Jenis awal: perpindahan tanpa otorisasi, pelanggaran zona, separation badge dalam simulasi, overdue, low battery, tag offline, serta gangguan gateway.

Gunakan status `open`, `acknowledged`, dan `resolved`. Acknowledge mencatat bahwa alert sudah dilihat, tanpa otomatis menyatakan masalah selesai. Satu kejadian tidak boleh menghasilkan alert baru pada setiap pembaruan data.

Kanal awal adalah dashboard. Kanal tambahan: `[TBD]`.

## Konfigurasi Dummy

| Parameter | Nilai demo | Catatan |
| --- | --- | --- |
| Pembaruan lokasi periodic | 60 detik | Dapat diganti sesuai integrasi |
| Ambang offline | 180 detik | Sesuaikan dengan heartbeat aktual |
| Timeout permintaan lokasi | 15 detik | Hanya untuk simulasi awal |
| Threshold low battery | 95% | Untuk memverifikasi fungsi alert, bukan operasional |
| Batas jarak badge | 2 meter | Belum menjadi spesifikasi final |
| Konfirmasi separation | 3 detik | Memerlukan data yang cukup sering |
| Konfirmasi pelanggaran zona | `[TBD]` | Buat sebagai parameter |

Simulator kedekatan badge menggunakan stream pengukuran tersendiri yang cukup sering untuk menguji durasi konfirmasi. Pembaruan posisi setiap 60 detik tidak dapat membuktikan pemisahan yang berlangsung hanya 3 detik. Interval dan SLA alert final harus ditetapkan bersama.

## To-do List

### P1 - Fondasi

- [ ] **SW-01:** Siapkan project, environment, README setup, dan mode DEMO.
- [ ] **SW-02:** Buat database schema, migration, dan seed dummy.
- [ ] **SW-03:** Implementasikan login serta hak akses pada backend.
- [ ] **SW-04:** Buat pengelolaan aset, tag, dan zona.
- [ ] **SW-05:** Buat penerimaan data, validasi, histori, dan posisi terakhir.
- [ ] **SW-06:** Buat simulator aset diam, bergerak, keluar zona, low battery, dan offline.

### P1-P2 - Tampilan dan Workflow

- [ ] **SW-07:** Buat dashboard daftar aset, pencarian, dan filter.
- [ ] **SW-08:** Buat peta detail, batas zona, timestamp, dan permintaan refresh.
- [ ] **SW-09:** Buat form serta daftar permintaan peminjaman.
- [ ] **SW-10:** Buat approval, rejection, dan pemeriksaan benturan jadwal.
- [ ] **SW-11:** Buat verifikasi pengambilan dan pengembalian dengan metode dummy.
- [ ] **SW-12:** Buat riwayat sesi, tracking, dan audit log.

### P2-P3 - Aturan dan Integrasi

- [ ] **SW-13:** Implementasikan aturan perpindahan, zona, dan masa izin.
- [ ] **SW-14:** Siapkan relasi badge dan simulasi pendampingan.
- [ ] **SW-15:** Buat notifikasi, acknowledgement, deduplikasi, dan device health.
- [ ] **SW-16:** Sambungkan adapter hardware dan verifikasi pembaruan data asli.

## Milestone

| Tahap | Target review | PIC | Target tanggal |
| --- | --- | --- | --- |
| M1 | SW-01 sampai SW-06 | `[NAMA]` | `[TANGGAL]` |
| M2 | SW-07 sampai SW-12 | `[NAMA]` | `[TANGGAL]` |
| M3 | SW-13 sampai SW-15 | `[NAMA]` | `[TANGGAL]` |
| M4 | SW-16 dan pengujian end-to-end | `[NAMA]` | `[TANGGAL]` |

Status pekerjaan: `To do`, `In progress`, `Review`, `Done`, atau `Blocked`.

## Menjalankan Project

> Langkah berikut masih placeholder. Lengkapi berdasarkan implementasi aktual sebelum menyerahkan milestone M1.

| Bagian | Informasi yang harus diisi |
| --- | --- |
| Stack dan versi runtime | `[TBD]` |
| Prasyarat sistem | `[TBD]` |
| Instalasi dependency | `[PERINTAH AKTUAL]` |
| Konfigurasi environment | `[NAMA FILE DAN VARIABEL]` |
| Database migration | `[PERINTAH AKTUAL]` |
| Seed dummy | `[PERINTAH AKTUAL]` |
| Menjalankan backend | `[PERINTAH AKTUAL]` |
| Menjalankan frontend | `[PERINTAH AKTUAL]` |
| Menjalankan simulator | `[PERINTAH AKTUAL]` |
| URL aplikasi dan dokumentasi API | `[URL PENGUJIAN]` |

Sediakan `.env.example` berisi nama variabel dan nilai contoh yang aman. Jangan memasukkan token, password asli, data pribadi pegawai, atau informasi internal mitra ke repository. Dokumentasikan cara membuat akun demo tanpa menyimpan kredensial produksi.

## Checklist Pengujian

- [ ] Alur request, approval, collection, penggunaan sah, dan return berjalan sampai selesai.
- [ ] Peminjam tidak dapat melakukan approval melalui UI maupun API.
- [ ] Perpindahan tanpa sesi aktif menghasilkan alert.
- [ ] Zona transit yang diizinkan tidak memicu pelanggaran.
- [ ] Zona terlarang memicu alert setelah konfirmasi.
- [ ] Izin expired tidak dapat digunakan untuk collection baru.
- [ ] Sesi aktif yang lewat waktu menjadi overdue.
- [ ] Badge sesuai, salah, berjauhan, dan hilang menghasilkan status yang berbeda dalam simulasi.
- [ ] Threshold baterai uji menghasilkan low battery.
- [ ] Perangkat offline menampilkan last-known location beserta waktunya.
- [ ] Payload invalid ditolak dan duplikasi ditangani.
- [ ] Data lama tidak menimpa posisi terbaru.
- [ ] Refresh yang gagal menghasilkan timeout.
- [ ] Data tetap tersimpan setelah aplikasi dijalankan ulang.

Catat input, hasil yang diharapkan, hasil aktual, dan bukti untuk setiap skenario. Pisahkan hasil simulasi dan hasil hardware asli.

## Definition of Done

Sebuah tugas dinyatakan selesai jika:

1. Fungsinya berjalan sesuai scope tugas.
2. Skenario normal, error, dan akses yang relevan telah diperiksa.
3. Hasil dapat didemonstrasikan dan memiliki bukti pengujian.
4. Dokumentasi dan konfigurasi terkait sudah diperbarui.
5. Placeholder yang tersisa dicatat secara jelas.
6. Hasil sudah direview bersama PM.

Fitur berbasis dummy belum menjadi bukti keberhasilan integrasi hardware.

## Kontribusi dan Laporan Progress

Gunakan ID tugas `SW-xx` pada issue atau catatan pekerjaan. Untuk setiap perubahan, jelaskan fungsi yang dikerjakan, cara menguji, dan bagian yang masih menggunakan dummy.

Format laporan progress:

- **Tugas:** `[SW-xx]`
- **Status:** `[STATUS]`
- **Hasil:** `[RINGKASAN DAN BUKTI]`
- **Kendala/keputusan:** `[HAL YANG PERLU DIBAHAS]`
- **Langkah berikutnya:** `[RENCANA]`

## Keputusan Terbuka

- [ ] Stack frontend, backend, database, dan versi runtime.
- [ ] Format API/payload, autentikasi perangkat, serta protokol komunikasi.
- [ ] Sumber perhitungan posisi: perangkat, gateway, atau backend.
- [ ] Floor plan final dan sistem koordinat.
- [ ] Interval pembaruan, heartbeat, timeout, dan SLA alert.
- [ ] Definisi perpindahan yang memerlukan izin.
- [ ] Metode identifikasi saat collection dan return.
- [ ] Mekanisme serta aturan pendampingan pengguna.
- [ ] Metode konversi tegangan ke persen baterai dan threshold operasional.
- [ ] Aturan revocation, cancellation, dan perubahan sesi aktif.
- [ ] Lingkungan deployment, retensi data, dan backup.
- [ ] PIC, jadwal milestone, visibilitas repository, dan lisensi.

## Handover

- [ ] Source code.
- [ ] README setup yang sudah menggunakan langkah aktual.
- [ ] Database schema/migration dan seed dummy.
- [ ] Dokumentasi API serta contoh data.
- [ ] Daftar konfigurasi dan keputusan yang belum final.
- [ ] Bukti pengujian serta known issues.
- [ ] Panduan demo dan pembuatan akun pengujian.

**PM:** `[NAMA PM]`  
**PIC software:** `[NAMA PIC]`  
**PIC hardware:** `[NAMA PIC]`  
**Lisensi:** `[TBD: ditetapkan sebelum publikasi repository]`
