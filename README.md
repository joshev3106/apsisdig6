# Multiplier 12-bit Array vs Radix-4 Booth (RTL hingga GDSII)

Tugas Besar Aplikasi Sistem Digital, Tema 05: Arithmetic & Computing Units.

## Anggota dan peran
| Nama | Peran |
|---|---|
| Joshev Imanuel Vivo Gedoan | RTL designer |
| Dwi Yudha Kartika Putransyah | Verification engineer |
| Mohamad Gilang Permana | Physical designer |

## Deskripsi
Dua core multiplier signed dengan antarmuka dan FSM yang sama (IDLE, LOAD, COMPUTE, DONE),
hanya blok multipliernya yang berbeda: `mult_array` (Baugh-Wooley) dan `mult_booth4` (radix-4 Booth).
Lebar operan diatur parameter `N` (default 12, hasil 24 bit; Booth mensyaratkan N genap).
Latensi dari `start` ke `done` adalah 3 siklus, dan `done` aktif satu siklus.

## Struktur
- `src/`: RTL core portabel (tanpa kode vendor, tanpa operator `*`)
- `tb/`: testbench self-checking, golden model Python, log, waveform
- `fpga/`: skrip Yosys dan nextpnr (iCE40 HX8K), laporan resource dan Fmax
- `librelane/`: `config.json` per core, hasil run di `results/` (GDS, metrik, laporan STA dan Yosys, `RUN_SOURCES.txt`)
- `docs/`: analisis log LibreLane, perbandingan FPGA vs ASIC. Laporan, slide, dan AI-use statement menyusul.

## Hasil ringkas (N = 12)
| Metrik | Array | Booth4 |
|---|---|---|
| Verifikasi (20.011 vektor, 5/5 transisi FSM) | 0 error | 0 error |
| FPGA iCE40: SB_LUT4 | 373 | 454 |
| FPGA iCE40: Fmax, rata-rata 5 seed | 85,1 MHz | 69,0 MHz |
| ASIC Sky130: area cell standar | 11.020,6 um2 | 10.805,4 um2 |
| ASIC Sky130: periode minimum (perkiraan dari slack) | sekitar 16,7 ns | sekitar 23,7 ns |
| ASIC Sky130: power, corner nom_tt, aktivitas bawaan | 196,2 uW | 259,7 uW |
| ASIC Sky130: DRC, LVS | 0, bersih | 0, bersih |

Angka FPGA adalah estimasi tool, bukan pengukuran pada perangkat. Penjelasan dan keterbatasannya ada di `docs/log_analysis.md` dan `docs/fpga_vs_asic.md`.

## Menjalankan
```bash
SRC="src/array_mult.sv src/booth4_mult.sv src/mult_top.sv src/mult_array.sv src/mult_booth4.sv"

# Lint (Verilator)
verilator --lint-only -Wall --top-module mult_array  $SRC
verilator --lint-only -Wall --top-module mult_booth4 $SRC

# Simulasi (Icarus Verilog); dump.vcd tertulis di direktori kerja
iverilog -g2012 -Wall -o /tmp/sim.out $SRC tb/testbench.sv && vvp /tmp/sim.out

# Golden model Python
python3 tb/golden_model.py 12

# FPGA (Yosys + nextpnr-ice40)
bash fpga/yosys_flow.sh
bash fpga/extra_checks.sh

# ASIC (jalankan di dalam nix-shell LibreLane)
librelane librelane/array/config.json
librelane librelane/booth4/config.json
```
Lebar bit simulasi diubah lewat `parameter N` di `tb/testbench.sv` (N sampai 8 diuji eksaustif, selain itu 20.000 vektor acak).
Icarus 12 mencetak pesan `sorry: constant selects in always_*`; pesan ini tidak memengaruhi hasil.

Kebutuhan: Icarus Verilog, Verilator, Python 3, Yosys, nextpnr-ice40, dan LibreLane (Sky130).

## Status
- [x] RTL (FSM enum, N parametrik) dan testbench self-checking, lint Verilator bersih
- [x] Golden model Python
- [x] FPGA: sintesis dan place-and-route iCE40 HX8K (resource, Fmax)
- [x] LibreLane Sky130 untuk kedua core: DRC 0, LVS bersih, tanpa pelanggaran setup dan hold
- [x] Analisis log dan perbandingan FPGA vs ASIC
- [ ] Laporan akhir, slide, AI-use statement
