module axi_lite_interconnect (
    input  wire        clk,
    input  wire        reset,

    // Master port
    input  wire [31:0] m_axi_awaddr,
    input  wire        m_axi_awvalid,
    output wire        m_axi_awready,
    input  wire [31:0] m_axi_wdata,
    input  wire [3:0]  m_axi_wstrb,
    input  wire        m_axi_wvalid,
    output wire        m_axi_wready,
    output wire [1:0]  m_axi_bresp,
    output wire        m_axi_bvalid,
    input  wire        m_axi_bready,
    input  wire [31:0] m_axi_araddr,
    input  wire        m_axi_arvalid,
    output wire        m_axi_arready,
    output wire [31:0] m_axi_rdata,
    output wire [1:0]  m_axi_rresp,
    output wire        m_axi_rvalid,
    input  wire        m_axi_rready,

    // Slave 0: ROM
    output wire [31:0] s0_axi_awaddr,  output wire        s0_axi_awvalid, input  wire        s0_axi_awready,
    output wire [31:0] s0_axi_wdata,   output wire [3:0]  s0_axi_wstrb,   output wire        s0_axi_wvalid,  input  wire        s0_axi_wready,
    input  wire [1:0]  s0_axi_bresp,   input  wire        s0_axi_bvalid,  output wire        s0_axi_bready,
    output wire [31:0] s0_axi_araddr,  output wire        s0_axi_arvalid, input  wire        s0_axi_arready,
    input  wire [31:0] s0_axi_rdata,   input  wire [1:0]  s0_axi_rresp,   input  wire        s0_axi_rvalid,  output wire        s0_axi_rready,

    // Slave 1: SRAM
    output wire [31:0] s1_axi_awaddr,  output wire        s1_axi_awvalid, input  wire        s1_axi_awready,
    output wire [31:0] s1_axi_wdata,   output wire [3:0]  s1_axi_wstrb,   output wire        s1_axi_wvalid,  input  wire        s1_axi_wready,
    input  wire [1:0]  s1_axi_bresp,   input  wire        s1_axi_bvalid,  output wire        s1_axi_bready,
    output wire [31:0] s1_axi_araddr,  output wire        s1_axi_arvalid, input  wire        s1_axi_arready,
    input  wire [31:0] s1_axi_rdata,   input  wire [1:0]  s1_axi_rresp,   input  wire        s1_axi_rvalid,  output wire        s1_axi_rready,

    // Slave 2: UART
    output wire [31:0] s2_axi_awaddr,  output wire        s2_axi_awvalid, input  wire        s2_axi_awready,
    output wire [31:0] s2_axi_wdata,   output wire [3:0]  s2_axi_wstrb,   output wire        s2_axi_wvalid,  input  wire        s2_axi_wready,
    input  wire [1:0]  s2_axi_bresp,   input  wire        s2_axi_bvalid,  output wire        s2_axi_bready,
    output wire [31:0] s2_axi_araddr,  output wire        s2_axi_arvalid, input  wire        s2_axi_arready,
    input  wire [31:0] s2_axi_rdata,   input  wire [1:0]  s2_axi_rresp,   input  wire        s2_axi_rvalid,  output wire        s2_axi_rready
);
    wire [2:0] wr_sel_dec;
    wire [2:0] rd_sel_dec;

    reg        wr_active;
    reg [2:0]  wr_sel_r;
    reg        rd_active;
    reg [2:0]  rd_sel_r;

    axi_decoder u_wr_dec (.addr(m_axi_awaddr), .sel(wr_sel_dec));
    axi_decoder u_rd_dec (.addr(m_axi_araddr), .sel(rd_sel_dec));

    wire [2:0] wr_sel = wr_active ? wr_sel_r : wr_sel_dec;
    wire [2:0] rd_sel = rd_active ? rd_sel_r : rd_sel_dec;

    always @(posedge clk) begin
        if (reset) begin
            wr_active <= 1'b0;
            wr_sel_r  <= 3'b001;
            rd_active <= 1'b0;
            rd_sel_r  <= 3'b001;
        end else begin
            if (!wr_active && m_axi_awvalid) begin
                wr_active <= 1'b1;
                wr_sel_r  <= wr_sel_dec;
            end else if (wr_active && m_axi_bvalid && m_axi_bready) begin
                wr_active <= 1'b0;
            end

            if (!rd_active && m_axi_arvalid) begin
                rd_active <= 1'b1;
                rd_sel_r  <= rd_sel_dec;
            end else if (rd_active && m_axi_rvalid && m_axi_rready) begin
                rd_active <= 1'b0;
            end
        end
    end

    // Shared address/data broadcast
    assign s0_axi_awaddr = m_axi_awaddr; assign s1_axi_awaddr = m_axi_awaddr; assign s2_axi_awaddr = m_axi_awaddr;
    assign s0_axi_wdata  = m_axi_wdata;  assign s1_axi_wdata  = m_axi_wdata;  assign s2_axi_wdata  = m_axi_wdata;
    assign s0_axi_wstrb  = m_axi_wstrb;  assign s1_axi_wstrb  = m_axi_wstrb;  assign s2_axi_wstrb  = m_axi_wstrb;
    assign s0_axi_araddr = m_axi_araddr; assign s1_axi_araddr = m_axi_araddr; assign s2_axi_araddr = m_axi_araddr;

    // One-hot gated VALID/READY fanout
    assign s0_axi_awvalid = m_axi_awvalid & wr_sel[0];
    assign s1_axi_awvalid = m_axi_awvalid & wr_sel[1];
    assign s2_axi_awvalid = m_axi_awvalid & wr_sel[2];

    assign s0_axi_wvalid  = m_axi_wvalid  & wr_sel[0];
    assign s1_axi_wvalid  = m_axi_wvalid  & wr_sel[1];
    assign s2_axi_wvalid  = m_axi_wvalid  & wr_sel[2];

    assign s0_axi_bready  = m_axi_bready  & wr_sel[0];
    assign s1_axi_bready  = m_axi_bready  & wr_sel[1];
    assign s2_axi_bready  = m_axi_bready  & wr_sel[2];

    assign s0_axi_arvalid = m_axi_arvalid & rd_sel[0];
    assign s1_axi_arvalid = m_axi_arvalid & rd_sel[1];
    assign s2_axi_arvalid = m_axi_arvalid & rd_sel[2];

    assign s0_axi_rready  = m_axi_rready  & rd_sel[0];
    assign s1_axi_rready  = m_axi_rready  & rd_sel[1];
    assign s2_axi_rready  = m_axi_rready  & rd_sel[2];

    // Return muxes to master
    assign m_axi_awready = (wr_sel[0] & s0_axi_awready) | (wr_sel[1] & s1_axi_awready) | (wr_sel[2] & s2_axi_awready);
    assign m_axi_wready  = (wr_sel[0] & s0_axi_wready)  | (wr_sel[1] & s1_axi_wready)  | (wr_sel[2] & s2_axi_wready);
    assign m_axi_bvalid  = (wr_sel[0] & s0_axi_bvalid)  | (wr_sel[1] & s1_axi_bvalid)  | (wr_sel[2] & s2_axi_bvalid);
    assign m_axi_bresp   = wr_sel[0] ? s0_axi_bresp : wr_sel[1] ? s1_axi_bresp : s2_axi_bresp;

    assign m_axi_arready = (rd_sel[0] & s0_axi_arready) | (rd_sel[1] & s1_axi_arready) | (rd_sel[2] & s2_axi_arready);
    assign m_axi_rvalid  = (rd_sel[0] & s0_axi_rvalid)  | (rd_sel[1] & s1_axi_rvalid)  | (rd_sel[2] & s2_axi_rvalid);
    assign m_axi_rdata   = rd_sel[0] ? s0_axi_rdata : rd_sel[1] ? s1_axi_rdata : s2_axi_rdata;
    assign m_axi_rresp   = rd_sel[0] ? s0_axi_rresp : rd_sel[1] ? s1_axi_rresp : s2_axi_rresp;
endmodule
