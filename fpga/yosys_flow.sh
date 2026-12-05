#!/usr/bin/env bash
# Yosys + nextpnr-ice40 (iCE40 HX8K), tanpa papan. Jalankan dari mana saja.
cd "$(dirname "$0")/.."
FREQ=${FREQ:-50}
SRC="src/array_mult.sv src/booth4_mult.sv src/mult_top.sv src/mult_array.sv src/mult_booth4.sv"
mkdir -p fpga/reports
for top in mult_array mult_booth4; do
  echo "=== $top"
  yosys -q -l fpga/reports/${top}_yosys.log -p "read_verilog -sv $SRC; synth_ice40 -top $top -json fpga/reports/$top.json; tee -o fpga/reports/${top}_stat.txt stat"
  nextpnr-ice40 --hx8k --package ct256 --json fpga/reports/$top.json \
    --freq $FREQ --seed 1 --pcf-allow-unconstrained \
    --log fpga/reports/${top}_nextpnr.txt || true
  grep -E "SB_LUT4|SB_CARRY|SB_DFF" fpga/reports/${top}_stat.txt
  grep -E "Max frequency" fpga/reports/${top}_nextpnr.txt | tail -1
done
