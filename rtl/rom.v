module rom #(
    parameter integer MEM_DEPTH = 2048
) (
    input  wire        clk,
    input  wire        reset,

    input  wire [31:0] s_axi_awaddr,
    input  wire        s_axi_awvalid,
    output wire        s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output wire        s_axi_wready,
    output wire [1:0]  s_axi_bresp,
    output wire        s_axi_bvalid,
    input  wire        s_axi_bready,

    input  wire [31:0] s_axi_araddr,
    input  wire        s_axi_arvalid,
    output wire        s_axi_arready,
    output wire [31:0] s_axi_rdata,
    output wire [1:0]  s_axi_rresp,
    output wire        s_axi_rvalid,
    input  wire        s_axi_rready
);
    reg        aw_got, w_got, b_vld;
    reg        r_valid_r;
    reg [31:0] r_data_r;

    assign s_axi_awready = !aw_got && !b_vld;
    assign s_axi_wready  = !w_got  && !b_vld;
    assign s_axi_bvalid  = b_vld;
    assign s_axi_bresp   = 2'b00;

    assign s_axi_arready = !r_valid_r;
    assign s_axi_rvalid  = r_valid_r;
    assign s_axi_rdata   = r_data_r;
    assign s_axi_rresp   = 2'b00;

    wire [31:0] rom_word;

`ifdef SYNTHESIS
    rom_lut u_rom_lut (
        .addr (s_axi_araddr[12:2]),
        .data (rom_word)
    );
`else
    reg [31:0]   mem [0:MEM_DEPTH-1];
    reg [1023:0] hex_file;
    integer      k;

    initial begin
        for (k = 0; k < MEM_DEPTH; k = k + 1) begin
            mem[k] = 32'h00000013; // Fill unused words with NOP
        end
        if ($value$plusargs("romhex=%s", hex_file)) begin
            $display("[ROM] loaded from plusarg: %0s", hex_file);
            $readmemh(hex_file, mem);
        end else begin
            $display("[ROM] loaded default: rtl/rom.hex");
            $readmemh("rtl/rom.hex", mem);
        end
    end

    assign rom_word = mem[s_axi_araddr[12:2]];
`endif

    always @(posedge clk) begin
        if (reset) begin
            aw_got    <= 1'b0;
            w_got     <= 1'b0;
            b_vld     <= 1'b0;
            r_valid_r <= 1'b0;
            r_data_r  <= 32'h0;
        end else begin
            // Ignore writes gracefully (read-only)
            if (s_axi_awvalid && s_axi_awready) aw_got <= 1'b1;
            if (s_axi_wvalid  && s_axi_wready)  w_got  <= 1'b1;

            if (aw_got && w_got && !b_vld) begin
                aw_got <= 1'b0;
                w_got  <= 1'b0;
                b_vld  <= 1'b1;
            end else if (b_vld && s_axi_bready) begin
                b_vld <= 1'b0;
            end

            // Read channel
            if (s_axi_arvalid && s_axi_arready) begin
                r_data_r  <= rom_word;
                r_valid_r <= 1'b1;
            end else if (r_valid_r && s_axi_rready) begin
                r_valid_r <= 1'b0;
            end
        end
    end
endmodule
