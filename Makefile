CROSS ?= $(shell command -v riscv32-unknown-elf-gcc >/dev/null 2>&1 && echo riscv32-unknown-elf- || echo riscv64-unknown-elf-)

CC      := $(CROSS)gcc
OBJCOPY := $(CROSS)objcopy
OBJDUMP := $(CROSS)objdump
SIZE    := $(CROSS)size

GREET_COUNT ?= 10

RTL_SRCS   := rtl/picorv32.v rtl/uart_tx.v rtl/uart_rx.v rtl/uart_axi.v \
              rtl/axi_decoder.v rtl/axi_lite_interconnect.v \
              rtl/rom.v rtl/sram.v rtl/top.v
SYNTH_SRCS := $(RTL_SRCS) rtl/rom_lut.v

.PHONY: fw uart wave_uart soc soc_quick soc_fast wave synth schematic lint clean

fw:
	mkdir -p build
	$(CC) -march=rv32i -mabi=ilp32 -nostartfiles -nostdlib \
		-DGREET_COUNT=$(GREET_COUNT) -T fw/link.ld -Wall -O2 \
		-o build/firmware.elf fw/crt0.S fw/main.c
	$(OBJCOPY) -O binary build/firmware.elf build/firmware.bin
	python3 fw/bin2hex.py build/firmware.bin > rtl/rom.hex
	python3 fw/gen_rom_case.py rtl/rom.hex > rtl/rom_lut.v
	$(SIZE) build/firmware.elf

uart:
	mkdir -p build
	iverilog -g2012 -Wall -s tb_uart -o build/sim_uart.vvp \
		rtl/uart_tx.v rtl/uart_rx.v tb/tb_uart.v
	vvp build/sim_uart.vvp -fst

wave_uart:
	gtkwave tb_uart.fst &

soc:
	$(MAKE) fw GREET_COUNT=10
	iverilog -g2012 -DGREET_COUNT=10 -s tb_top -o build/sim_soc.vvp $(RTL_SRCS) tb/tb_top.v
	vvp build/sim_soc.vvp -fst +romhex=rtl/rom.hex

soc_quick:
	$(MAKE) fw GREET_COUNT=1
	iverilog -g2012 -DGREET_COUNT=1 -s tb_top -o build/sim_soc_quick.vvp $(RTL_SRCS) tb/tb_top.v
	vvp build/sim_soc_quick.vvp -fst +romhex=rtl/rom.hex

soc_fast:
	$(MAKE) fw GREET_COUNT=10
	iverilog -g2012 -DGREET_COUNT=10 -s tb_top -o build/sim_soc.vvp $(RTL_SRCS) tb/tb_top.v
	vvp build/sim_soc.vvp -none +romhex=rtl/rom.hex

wave:
	gtkwave tb_top.fst &

synth:
	$(MAKE) fw GREET_COUNT=10
	yosys -p "read_verilog -DSYNTHESIS $(SYNTH_SRCS); synth -top top; stat; write_json build/top.json; write_verilog build/synth.v"

schematic:
	mkdir -p build
	yosys -p "read_verilog rtl/uart_tx.v; proc; opt; show -format svg -prefix build/uart_tx uart_tx"

lint:
	$(MAKE) fw GREET_COUNT=10
	verilator --lint-only -Wall -Wno-PINMISSING -Wno-UNUSED -DSYNTHESIS --top-module top $(SYNTH_SRCS)

clean:
	rm -rf build/* tb_top.fst tb_uart.fst rtl/rom.hex rtl/rom_lut.v
