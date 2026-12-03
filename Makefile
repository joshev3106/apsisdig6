SRC = src/array_mult.sv src/booth4_mult.sv src/mult_top.sv src/mult_array.sv src/mult_booth4.sv
N     ?= 12
NRAND ?= 20000

sim:
	mkdir -p build tb/logs tb/waveforms
	iverilog -g2012 -Wall -P tb.N=$(N) -P tb.NRAND=$(NRAND) -o build/sim_N$(N).out $(SRC) tb/testbench.sv
	cd build && vvp sim_N$(N).out | tee ../tb/logs/sim_N$(N).log
	mv build/dump.vcd tb/waveforms/dump_N$(N).vcd

lint:
	verilator --lint-only -Wall --top-module mult_array  $(SRC)
	verilator --lint-only -Wall --top-module mult_booth4 $(SRC)

.PHONY: sim lint
