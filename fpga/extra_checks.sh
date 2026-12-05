#!/usr/bin/env bash
# Jalankan setelah yosys_flow.sh. Sebaran seed dan sintesis blok multiplier saja.
cd "$(dirname "$0")/.."
OUT=fpga/reports/extra_checks.txt
{
  echo "## Fmax seed 1..5 (target 50 MHz)"
  for s in 1 2 3 4 5; do for t in mult_array mult_booth4; do
    nextpnr-ice40 --hx8k --package ct256 --json fpga/reports/$t.json --freq 50 --seed $s --pcf-allow-unconstrained 2>&1 | grep "Max frequency" | tail -1 | sed "s/^/$t seed $s: /"
  done; done
  echo "## Blok multiplier saja"
  for m in array_mult booth4_mult; do
    yosys -p "read_verilog -sv src/array_mult.sv src/booth4_mult.sv; synth_ice40 -top $m; tee -o /tmp/$m.txt stat" >/dev/null
    echo "== $m"; grep -E "SB_LUT4|SB_CARRY" /tmp/$m.txt
  done
} | tee $OUT
