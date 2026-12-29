#!/usr/bin/env python3
import sys

with open(sys.argv[1], "r") as f:
    lines = [line.strip() for line in f if line.strip()]

print("module rom_lut (")
print("    input  wire [10:0] addr,")
print("    output reg  [31:0] data")
print(");")
print("    always @(*) begin")
print("        case (addr)")
for idx, word in enumerate(lines):
    print(f"            11'd{idx}: data = 32'h{word};")
print("            default: data = 32'h00000013; // NOP (ADDI x0, x0, 0)")
print("        endcase")
print("    end")
print("endmodule")
