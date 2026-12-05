# FPGA vs ASIC: multiplier array vs radix-4 Booth (N = 12)

Dokumen ini membandingkan dua arsitektur multiplier signed 12 bit pada dua alur sintesis. RTL di `src/` identik untuk keduanya: FSM, register operan, dan register hasil sama, hanya blok multiplier yang berbeda (52 flip-flop di kedua core, baik di FPGA maupun di ASIC).

Tabel FPGA dan ASIC sengaja dipisah, karena teknologinya berbeda (LUT4 vs standard cell Sky130) dan angka absolutnya tidak boleh dicampur.

## 1. Metode

| Aspek | FPGA | ASIC |
|---|---|---|
| Alur | Yosys 0.52 `synth_ice40` + nextpnr-ice40 0.9-3 | LibreLane (Yosys, OpenROAD, OpenSTA), Sky130 HD |
| Target | iCE40 HX8K, paket ct256 | Sky130, `CLOCK_PERIOD` 40 ns |
| Pengaturan | target 50 MHz, pin otomatis (tanpa PCF), seed 1 untuk alur bawaan dan seed 1 sampai 5 untuk uji sebaran | konfigurasi identik untuk kedua core |
| Run | `fpga/yosys_flow.sh`, `fpga/extra_checks.sh`, laporan di `fpga/reports/` | `RUN_2026-12-05_18-48-23` (array), `RUN_2026-12-05_18-53-00` (Booth4) |
| Sifat angka | Estimasi timing nextpnr pasca-routing | Hasil signoff (DRC, LVS, antenna lolos) |

## 2. Hasil FPGA (iCE40 HX8K)

| Metrik | Array | Booth radix-4 | Selisih Booth |
|---|---|---|---|
| SB_LUT4, core lengkap | 373 | 454 | +21,7% |
| SB_LUT4, blok multiplier saja | 369 | 439 | +19,0% |
| SB_CARRY | 17 | 29 | +12 |
| Flip-flop (SB_DFF + SB_DFFESR) | 52 | 52 | sama |
| DSP | 0 | 0 | HX8K tidak punya blok DSP, dan tidak ada operator `*` di `src/` |
| Fmax, seed 1 (alur bawaan) | 87,16 MHz | 64,41 MHz | -26,1% |
| Fmax, rata-rata 5 seed | 85,08 MHz | 69,01 MHz | -18,9% |
| Fmax, rentang 5 seed | 82,96 sampai 87,16 MHz | 64,41 sampai 71,50 MHz | tidak tumpang tindih |
| Critical path, dari rata-rata periode 5 seed | 11,76 ns | 14,51 ns | +23,4% |

Selisih Fmax per seed berkisar -13,8% sampai -26,1%. Seed 1 adalah hasil terendah Booth, jadi -26,1% bukan nilai tipikal. Gunakan rata-rata dan rentang 5 seed.

Seed per seed (MHz): array 87,16 / 85,19 / 85,24 / 82,96 / 84,83, Booth 64,41 / 70,79 / 69,15 / 71,50 / 69,18.

## 3. Hasil ASIC (Sky130, 40 ns)

| Metrik | Array | Booth radix-4 | Selisih Booth |
|---|---|---|---|
| Cell standar | 1286 | 1236 | -3,9% |
| Area cell standar | 11.020,6 um2 | 10.805,4 um2 | -1,95% |
| Flip-flop | 52 | 52 | sama |
| Periode minimum (perkiraan dari slack, corner ss) | sekitar 16,7 ns | sekitar 23,7 ns | sekitar +42% |
| Power total (corner nom_tt) | 196,2 uW | 259,7 uW | +32,4% |
| DRC, LVS, antenna, setup, hold | 0 / lolos | 0 / lolos | sama |

## 4. Perbandingan arah

| Pertanyaan | FPGA | ASIC | Sama? |
|---|---|---|---|
| Siapa yang lebih cepat? | Array (Fmax Booth sekitar 19% lebih rendah) | Array (periode Booth sekitar 42% lebih panjang) | ya |
| Siapa yang lebih kecil? | Array (Booth +22% LUT) | Booth (hanya -2% area) | **tidak** |

Kecepatan: array lebih cepat di kedua platform, dan di FPGA itu berlaku pada kelima seed (rentang Fmax tidak tumpang tindih). Ukuran: arahnya berbeda. Di ASIC selisihnya sangat tipis (sekitar 2%), sedangkan di FPGA Booth jelas lebih besar.

## 5. Pengamatan dari laporan

- Critical path FPGA array (seed 1): register operan (`a_r[5]`) melewati sekitar tujuh LUT lalu satu carry chain menuju register hasil, 11,47 ns (53% routing).
- Critical path FPGA Booth (seed 1): dari `a_r[0]`, melewati dua carry chain berurutan dengan sekitar enam LUT di antaranya, 15,53 ns (61% routing).
- Di ASIC (corner ss, 40 ns), critical path array melewati 2 buffer fanout (2,12 ns), sedangkan Booth melewati 6 buffer (7,20 ns).
- Sintesis blok multiplier saja (tanpa FSM dan register): array 369 LUT dan 17 SB_CARRY, Booth 439 LUT dan 29 SB_CARRY. Dari selisih 81 LUT pada core lengkap, 70 LUT (sekitar 86%) sudah ada di blok multiplier. Jadi selisih ukuran di FPGA bersumber dari blok multiplier, bukan dari FSM dan register.
- Logika di luar blok multiplier tidak persis sama setelah optimisasi: 4 LUT pada array dan 15 LUT pada Booth (373 - 369 dan 454 - 439), meskipun RTL FSM dan register identik. Penyebabnya belum diselidiki.

## 6. Dugaan (belum diuji)

- iCE40 punya carry chain dedicated (SB_CARRY), sehingga penjumlahan murah di FPGA. Encoder Booth dan pemilih partial product 0/+-A/+-2A harus dibangun dari LUT4 biasa. Itu mungkin penyebab blok Booth lebih besar, tetapi pengujian blok di atas hanya menunjukkan **di mana** selisihnya berada, bukan **mengapa**.
- Di standard cell, selisih area hampir hilang. Penyebabnya belum diselidiki. Rincian jenis cell per blok bisa dilihat dengan mensintesis blok multiplier terpisah di LibreLane.

## 7. Keterbatasan

- Lima seed per core. Fmax bergantung pada seed (simpangan baku sekitar 1,5 MHz untuk array dan 2,8 MHz untuk Booth).
- Periode minimum ASIC adalah perkiraan dari slack di periode 40 ns, bukan hasil pengetatan periode.
- Power ASIC memakai aktivitas bawaan tool, bukan vektor dari simulasi, jadi hanya valid sebagai perbandingan relatif.
- Pin FPGA ditempatkan otomatis. Jalur I/O di laporan nextpnr tidak mewakili desain dengan pin nyata.
- Seluruh angka FPGA adalah hasil place-and-route open-source (estimasi tool), bukan pengukuran pada perangkat.
