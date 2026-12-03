# Multiplier 12-bit Array vs Radix-4 Booth (RTL hingga GDSII)

Tugas Besar Aplikasi Sistem Digital, Tema 05: Arithmetic & Computing Units.

## Anggota dan peran
| Nama | Peran |
|---|---|
| Joshev Imanuel Vivo Gedoan | RTL designer |
| (isi) | Verification engineer |
| (isi) | Physical designer |

## Deskripsi
Dua core multiplier signed dengan antarmuka dan FSM yang sama (IDLE, LOAD, COMPUTE, DONE),
hanya blok multipliernya yang berbeda: `mult_array` (Baugh-Wooley) dan `mult_booth4` (radix-4 Booth).
Lebar operan diatur parameter `N` (default 12, hasil 24 bit; Booth mensyaratkan N genap).

## Struktur
- `src/`: RTL core portabel (tanpa kode vendor)
- `tb/`: testbench self-checking, log, waveform
- `fpga/`: wrapper, constraint, laporan, demo
- `librelane/`: config.json, GDS, laporan dan log
- `docs/`: laporan, slide, analisis log, tabel FPGA vs ASIC, AI-use statement

## Menjalankan
```bash
make sim                  # N=12, 20.000 vektor acak; log ke tb/logs, waveform ke tb/waveforms
make sim NRAND=200000     # lebih banyak vektor acak (lebih lama)
make sim N=8              # N lain (N <= 8 diuji eksaustif)
make lint         # Verilator -Wall untuk kedua core
```
Kebutuhan: Icarus Verilog dan Verilator.

## Status
- [x] RTL dan testbench self-checking
- [ ] FPGA (W12)
- [ ] LibreLane, GDS DRC 0 dan LVS bersih (W13)
- [ ] Laporan akhir (W14 sampai W16)
