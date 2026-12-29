module rom_lut (
    input  wire [10:0] addr,
    output reg  [31:0] data
);
    always @(*) begin
        case (addr)
            11'd0: data = 32'h00010137;
            11'd1: data = 32'h0FC10113;
            11'd2: data = 32'h0D800293;
            11'd3: data = 32'h00010317;
            11'd4: data = 32'hFF430313;
            11'd5: data = 32'h00010397;
            11'd6: data = 32'hFEC38393;
            11'd7: data = 32'h00737C63;
            11'd8: data = 32'h0002AE03;
            11'd9: data = 32'h01C32023;
            11'd10: data = 32'h00428293;
            11'd11: data = 32'h00430313;
            11'd12: data = 32'hFEDFF06F;
            11'd13: data = 32'h00010317;
            11'd14: data = 32'hFCC30313;
            11'd15: data = 32'h00010397;
            11'd16: data = 32'hFC438393;
            11'd17: data = 32'h00737863;
            11'd18: data = 32'h00032023;
            11'd19: data = 32'h00430313;
            11'd20: data = 32'hFF5FF06F;
            11'd21: data = 32'h008000EF;
            11'd22: data = 32'h0000006F;
            11'd23: data = 32'h00A00593;
            11'd24: data = 32'h00000617;
            11'd25: data = 32'h07660613;
            11'd26: data = 32'h100006B7;
            11'd27: data = 32'h04800713;
            11'd28: data = 32'h00000797;
            11'd29: data = 32'h04C78793;
            11'd30: data = 32'h00178793;
            11'd31: data = 32'h00E68023;
            11'd32: data = 32'h0007C703;
            11'd33: data = 32'hFEC79AE3;
            11'd34: data = 32'hFFF58593;
            11'd35: data = 32'hFE0590E3;
            11'd36: data = 32'h10000737;
            11'd37: data = 32'h100006B7;
            11'd38: data = 32'h00870713;
            11'd39: data = 32'h00468693;
            11'd40: data = 32'h10000637;
            11'd41: data = 32'h00072783;
            11'd42: data = 32'h0027F793;
            11'd43: data = 32'hFE078CE3;
            11'd44: data = 32'h0006C783;
            11'd45: data = 32'h00F60023;
            11'd46: data = 32'hFEDFF06F;
            11'd47: data = 32'h6C6C6548;
            11'd48: data = 32'h6544206F;
            11'd49: data = 32'h6B617065;
            11'd50: data = 32'h6F726620;
            11'd51: data = 32'h694E206D;
            11'd52: data = 32'h74696C65;
            11'd53: data = 32'h00000A21;
            default: data = 32'h00000013; // NOP (ADDI x0, x0, 0)
        endcase
    end
endmodule
