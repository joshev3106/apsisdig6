# fpga/

Sisi FPGA dari tugas besar: multiplier array vs radix-4 Booth, N = 12.

## Isi

- `yosys_flow.sh`: sintesis Yosys (`synth_ice40`) dan place-and-route nextpnr-ice40 untuk `mult_array` dan `mult_booth4` (seed 1).
- `extra_checks.sh`: uji sebaran Fmax untuk seed 1 sampai 5, dan sintesis blok multiplier saja (`array_mult`, `booth4_mult`). Jalankan setelah `yosys_flow.sh`.
- `reports/`: keluaran teks (`*_yosys.log`, `*_stat.txt`, `*_nextpnr.txt`, `extra_checks.txt`). File `.json` hasil sintesis tidak di-commit.

## Cara menjalankan

```bash
sudo apt install -y yosys nextpnr-ice40
bash fpga/yosys_flow.sh              # target 50 MHz
bash fpga/extra_checks.sh            # sebaran seed dan blok multiplier
FREQ=80 bash fpga/yosys_flow.sh      # target clock lain
```

Versi yang dipakai: Yosys 0.52, nextpnr-ice40 0.9-3, target iCE40 HX8K (ct256).

## Sumber angka

Resource dan Fmax berasal dari place-and-route open-source (Yosys dan nextpnr-ice40, model timing iCE40 HX8K, pin otomatis tanpa PCF). Angka ini estimasi dari tool, bukan pengukuran pada perangkat.

## Hasil

Ringkasan dan perbandingan dengan sisi ASIC ada di `docs/fpga_vs_asic.md`.
