# PicoRV32 RISC-V SoC Subsystem (RTL-to-GDSII on SkyWater 130nm)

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
