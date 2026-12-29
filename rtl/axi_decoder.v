module axi_decoder (
    input  wire [31:0] addr,
    output reg  [2:0]  sel
);
    always @(*) begin
        casez (addr)
            32'h0000_????: sel = 3'b001; // S0: ROM
            32'h0001_????: sel = 3'b010; // S1: SRAM
            32'h1000_000?: sel = 3'b100; // S2: UART
            default:       sel = 3'b001; // Safe default -> ROM
        endcase
    end
endmodule
