# PicoRV32 RISC-V SoC Subsystem (RTL-to-GDSII on SkyWater 130nm)

![ISA](https://img.shields.io/badge/ISA-RISC--V%20RV32I-blue)
![Bus](https://img.shields.io/badge/Bus-AXI4--Lite-informational)
![PDK](https://img.shields.io/badge/PDK-SkyWater%20130nm-orange)
![Signoff](https://img.shields.io/badge/DRC%20%2F%20LVS-0%20Errors-brightgreen)

An end-to-end **RISC-V System-on-Chip (SoC)** built from bare-metal C/Assembly firmware and ASIC-clean Verilog RTL to a DRC/LVS-clean **SkyWater 130nm (`sky130A`) GDSII** layout using a 100% open-source EDA flow (**RISC-V GCC, Icarus Verilog, GTKWave, Yosys, LibreLane, OpenROAD, OpenSTA, Magic, Netgen, and KLayout**).

<!-- Replace with your native KLayout screenshot (File -> Screenshot) -->
<p align="center">
  <img src="docs/top_gds.png" alt="SkyWater 130nm GDSII Layout of PicoRV32 SoC" width="600"/>
</p>

---

## System Architecture

The top-level chip (`top`) exposes 4 external ports (`clk`, `reset`, `uart_tx`, `uart_rx`) running at **50 MHz (`20 ns`)**. It integrates the open-source **PicoRV32 (RV32I)** processor core with custom AXI4-Lite fabric, on-chip memories, and a UART peripheral.

```text
                       +-------------------------------------------+
                       |                  top.v                    |
  clk     -----------> |                                           |
  reset   -----------> |  +------------------+                     |
                       |  |  PicoRV32 Core   | (Native mem bus)    |
                       |  |     (RV32I)      |                     |
                       |  +--------+---------+                     |
                       |           |                               |
                       |  +--------v---------+                     |
                       |  | 5-State CPU-to-  |                     |
                       |  | AXI4-Lite Bridge |                     |
                       |  +--------+---------+                     |
                       |           | (5-channel AXI4-Lite)         |
                       |  +--------v-----------------------------+ |
                       |  |   1-to-3 AXI4-Lite Interconnect +    | |
                       |  |       One-Hot Address Decoder        | |
                       |  +----+-------------+--------------+----+ |
                       |       | S0          | S1           | S2   |
                       |  +----v-----+  +----v-----+  +-----v----+ |
                       |  |   ROM    |  |   SRAM   |  | UART AXI | ---> uart_tx
                       |  |  (8 KB)  |  | (256 B)  |  | (8N1 TX/ | <--- uart_rx
                       |  | dual-path|  | byte-en  |  |   RX)    | |
                       |  +----------+  +----------+  +----------+ |
                       +-------------------------------------------+
