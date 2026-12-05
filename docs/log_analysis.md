# Analisis Log LibreLane: Multiplier 12-bit Array vs Radix-4 Booth

Draf untuk `docs/log_analysis.md`. Semua angka berasal dari run LibreLane pada Sky130 (sky130_fd_sc_hd),
`CLOCK_PERIOD` = 40 ns, N = 12, satu run per arsitektur dengan konfigurasi yang sama.
Bagian bertanda **Dugaan** belum diuji dan harus diverifikasi atau dihapus sebelum masuk laporan.

- Run array: `librelane/array/runs/RUN_2026-12-04_15-08-55`
- Run Booth4: `librelane/booth4/runs/RUN_2026-12-05_15-48-40`
- TODO: isi versi LibreLane, Yosys, OpenROAD, dan PDK.

## 1. Ringkasan hasil

| Metrik | Array | Booth4 |
|---|---|---|
| Cell hasil Yosys (pra-PnR) | 862 | 826 |
| Flip-flop | 52 | 52 |
| Area cell Yosys | 8.897,3 µm² | 8.803,4 µm² |
| Cell akhir (termasuk buffer timing, clock, tap) | 1286 | 1236 |
| Area cell standar akhir | 11.020,6 µm² | 10.805,4 µm² |
| Die | 144,4 x 155,2 µm (22.409,8 µm²) | 143,7 x 154,5 µm (22.199,1 µm²) |
| Core | 17.718,2 µm² | 17.296,6 µm² |
| Utilisasi | 62,2% | 62,5% |
| Setup WS (worst corner) | +23,30 ns | +16,29 ns |
| Hold WS (worst corner) | +0,323 ns | +0,133 ns |
| Perkiraan periode minimum | sekitar 16,7 ns | sekitar 23,7 ns |
| Power (corner nom_tt) | 196,2 µW | 259,7 µW |
| DRC (Magic, KLayout), LVS, antenna | 0, lolos, lolos | 0, lolos, lolos |
| Pelanggaran max slew (corner ss terburuk) | 391 | 412 |

Perkiraan periode minimum dihitung dari 40 ns dikurangi setup slack, jadi hanya perkiraan kasar.

## 2. Yosys: statistik sel

**Pertanyaan: bagian RTL mana yang membuat sel paling banyak?**

- Desain di-flatten, sehingga laporan tidak memisahkan multiplier dari FSM dan register.
- Bagian yang identik di kedua core: 52 flip-flop (1.106,06 µm², sekitar 12,4 sampai 12,6% area Yosys) dan 24 `mux2_1`.
- Logika kombinasional menyumbang sekitar 87,5% area di kedua core (array 7.791,2 µm²; Booth 7.697,4 µm²). Karena FSM dan register identik, selisih antar arsitektur ada di blok multiplier.
- Komposisi sel berbeda:

| Jenis sel | Array | Booth4 |
|---|---|---|
| nand2 / nand3 / and4 | 76 / 39 / 37 | 51 / 11 / 2 |
| a22o / a221o | 22 / 0 | 54 / 18 |
| xor2 + xnor2 | 18 + 69 = 87 (sekitar 1.415 µm², 15,9% area Yosys) | 49 + 81 = 130 (sekitar 2.114 µm², 24,0% area Yosys) |

- Pola ini konsisten dengan struktur masing-masing: array membangkitkan partial product dengan gerbang AND/NAND, sedangkan Booth memakai logika pemilih (a22o, a221o) dan XOR/XNOR (negasi dan penjumlahan).
- Total cell Booth 36 lebih sedikit (826 vs 862), tetapi area logikanya hanya sekitar 1,2% lebih kecil karena sel Booth rata-rata sedikit lebih besar.
- Selisih ini kecil dan berasal dari satu run. Perlakukan sebagai hampir sama.

## 3. OpenSTA: critical path

Kedua path adalah register ke register, dari register operan ke register hasil, di corner max_ss_100C_1v60.

| Komponen path | Array | Booth4 |
|---|---|---|
| Titik awal | `u.b_r[1]` | `u.a_r[1]` |
| Delay path (tanpa latensi clock) | 16,16 ns | 23,16 ns |
| Buffer fanout | 2 buffer, 2,12 ns (13%) | 6 buffer, 7,20 ns (31%) |
| Gerbang logika | 19 gerbang, 13,31 ns (82%) | 18 gerbang, 15,30 ns (66%) |
| clk-to-Q | 0,70 ns | 0,64 ns |

- Selisih 7,0 ns: sekitar 72% berasal dari buffer fanout, sekitar 28% dari gerbang logika.
- Kedalaman logika serupa (19 vs 18 gerbang). Perbedaan terbesar ada pada buffer fanout berantai.
- Semua buffer fanout bertipe `clkdlybuf4s25_1`, sel buffer kecil dan lambat (sekitar 1,0 sampai 1,4 ns per buffer dengan fanout 8 sampai 10).
- Jenis gerbang pada path (a21o, and3, or3, a311o, dan seterusnya) khas logika carry, tetapi tidak membentuk rantai berulang yang rapi. Operator `+` sudah disusun ulang oleh ABC, jadi path ini tidak boleh disebut ripple-carry.
- **Dugaan:** sebagian keterlambatan Booth adalah akibat pilihan resizer (buffer kecil berantai), bukan sifat arsitektur. Belum diuji dengan periode clock yang lebih ketat.

## 4. OpenROAD: floorplan dan placement

**Pertanyaan: area ditentukan oleh logika, I/O, atau routing?**

- Kedua core memiliki 52 pin I/O. Die hampir sama (22.410 vs 22.199 µm²) dengan utilisasi hampir sama (62,2% vs 62,5%).
- Utilisasi sama dengan area cell standar dibagi area core (misalnya array 11.020,6 / 17.718,2 = 62,2%). Ukuran die mengikuti area logika.
- Kesimpulan: area ditentukan oleh **logika**. Dengan 52 pin pada keliling die sekitar 600 µm, I/O tampaknya bukan pembatas. Ini kesimpulan dari pola ini, bukan pengukuran langsung.

## 5. OpenROAD: power (corner nom_tt_025C_1v80)

| Grup | Array | Booth4 |
|---|---|---|
| Sequential | 56,7 µW (28,9%) | 57,5 µW (22,1%) |
| Kombinasional | 71,5 µW (36,4%) | 134,9 µW (51,9%) |
| Clock | 68,0 µW (34,6%) | 67,3 µW (25,9%) |
| Total | 196,2 µW | 259,7 µW |
| Internal / switching | 67% / 33% | 62% / 38% |
| Leakage | di bawah 0,01% | di bawah 0,01% |

- Selisih total +63,5 µW (+32%). Sebagian besar (63,4 µW) ada di logika kombinasional. Sequential dan clock hampir identik.
- Logika kombinasional Booth memakai power sekitar 1,9 kali array, meskipun jumlah cell-nya lebih sedikit.
- **Dugaan (belum diuji):** Booth memiliki lebih banyak XOR/XNOR (130 vs 87), yang umumnya memiliki aktivitas switching tinggi. Laporan power per grup tidak memisahkan power per jenis sel, jadi dugaan ini belum bisa dipastikan.
- Power dihitung dengan aktivitas bawaan tool, bukan dari vektor simulasi. Pakai hanya sebagai perbandingan relatif.
- `power__total` di `metrics.json` (230,5 dan 305,4 µW) berbeda dari total corner nom_tt di atas, tetapi rasionya serupa. Sebut corner-nya setiap melaporkan power.

## 6. Routing dan signoff

| Metrik | Array | Booth4 |
|---|---|---|
| Jumlah net | 1054 | 1009 |
| Estimasi wirelength routing | 22.825 | 23.632 |
| Via global route | 7486 | 7182 |
| Pelanggaran antenna | 0 | 0 |
| DRC Magic / KLayout / LVS | 0 / 0 / lolos | 0 / 0 / lolos |

- Router menemukan pelanggaran DRC pada iterasi awal (iterasi 0: 383 pada array, 345 pada Booth4) dan memperbaikinya sampai 0 pada hasil akhir.
- Angka wirelength diambil apa adanya dari `metrics.json`. Bandingkan hanya secara relatif.
- Layout bersih pada kedua core.

## 7. Pelanggaran max slew

- Batas slew 0,750 ns. Pelanggaran hanya terjadi di corner lambat dan nominal: array 391 (ss), 33 (tt); Booth4 412 (ss), 11 (tt); corner ff nol.
- Pelanggaran terburuk: array 1,319 ns, Booth4 1,352 ns.
- Pelanggaran terkonsentrasi di sekitar 36 sampai 37 net buffer `fanoutNN`; ratusan pin hanya penerima di net yang sama.
- Pada array, sumber buffer yang melanggar: bit register operan (30 dari 36) dan sinyal kontrol (reset dan state). Tiga pelanggaran terburuk berasal dari `rst` dan `u.state[1]`.
- Pelanggaran slew bersifat elektrik dan tidak memengaruhi hitungan setup dan hold (keduanya 0).
- Buffer yang dipilih resizer adalah sel kecil `clkdlybuf4s25_1`. Alasan pemilihannya belum dianalisis.

## 8. Kesimpulan sementara

1. Array lebih cepat pada N = 12 (sekitar 16,7 vs 23,7 ns) dan lebih hemat daya (-24% total pada nom_tt).
2. Booth sedikit lebih kecil, tetapi selisih area logika hanya sekitar 1,2% dan masih di dalam dugaan derau satu run.
3. Keterlambatan Booth bersumber dari fanout tinggi dan buffer berantai pada critical path, bukan kedalaman logika.
4. Selisih power hampir seluruhnya di logika kombinasional.
5. Kedua layout bersih (DRC 0, LVS lolos, setup dan hold terpenuhi di 40 ns).

## 9. Keterbatasan

- Satu run per arsitektur, satu lebar (N = 12), satu periode (40 ns), dan satu PDK.
- Periode minimum hanyalah perkiraan dari slack.
- Power memakai aktivitas bawaan tool.
- Perbandingan dengan sisi FPGA (resource dan Fmax) belum dilengkapi, lihat `docs/fpga_vs_asic.md`.
