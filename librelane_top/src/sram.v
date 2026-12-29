module sram #(
    parameter integer MEM_DEPTH = 64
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
    reg [31:0] mem [0:MEM_DEPTH-1];

    reg        aw_got, w_got, b_vld;
    reg [31:0] aw_addr_r, w_data_r;
    reg [3:0]  w_strb_r;

    reg        r_vld;
    reg [31:0] r_data_r;

    integer i;

    assign s_axi_awready = !aw_got && !b_vld;
    assign s_axi_wready  = !w_got  && !b_vld;
    assign s_axi_bvalid  = b_vld;
    assign s_axi_bresp   = 2'b00;

    assign s_axi_arready = !r_vld;
    assign s_axi_rvalid  = r_vld;
    assign s_axi_rdata   = r_data_r;
    assign s_axi_rresp   = 2'b00;

    always @(posedge clk) begin
        if (reset) begin
            aw_got    <= 1'b0;
            w_got     <= 1'b0;
            b_vld     <= 1'b0;
            aw_addr_r <= 32'h0;
            w_data_r  <= 32'h0;
            w_strb_r  <= 4'h0;
            r_vld     <= 1'b0;
            r_data_r  <= 32'h0;
            for (i = 0; i < MEM_DEPTH; i = i + 1) begin
                mem[i] <= 32'h0;
            end
        end else begin
            if (s_axi_awvalid && s_axi_awready) begin
                aw_got    <= 1'b1;
                aw_addr_r <= s_axi_awaddr;
            end

            if (s_axi_wvalid && s_axi_wready) begin
                w_got    <= 1'b1;
                w_data_r <= s_axi_wdata;
                w_strb_r <= s_axi_wstrb;
            end

            if (aw_got && w_got && !b_vld) begin
                if (w_strb_r[0]) mem[aw_addr_r[7:2]][ 7: 0] <= w_data_r[ 7: 0];
                if (w_strb_r[1]) mem[aw_addr_r[7:2]][15: 8] <= w_data_r[15: 8];
                if (w_strb_r[2]) mem[aw_addr_r[7:2]][23:16] <= w_data_r[23:16];
                if (w_strb_r[3]) mem[aw_addr_r[7:2]][31:24] <= w_data_r[31:24];
                aw_got <= 1'b0;
                w_got  <= 1'b0;
                b_vld  <= 1'b1;
            end else if (b_vld && s_axi_bready) begin
                b_vld <= 1'b0;
            end

            if (s_axi_arvalid && s_axi_arready) begin
                r_data_r <= mem[s_axi_araddr[7:2]];
                r_vld    <= 1'b1;
            end else if (r_vld && s_axi_rready) begin
                r_vld <= 1'b0;
            end
        end
    end
endmodule
