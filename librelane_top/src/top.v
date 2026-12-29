module top (
    input  wire clk,     // 50 MHz system clock
    input  wire reset,   // Active-HIGH synchronous reset (>= 2 cycles)
    output wire uart_tx, // Serial TX output
    input  wire uart_rx  // Serial RX input
);
    wire resetn = ~reset;

    // PicoRV32 native memory bus
    (* keep *) wire        cpu_mem_valid;
    (* keep *) wire        cpu_mem_instr;
    (* keep *) wire        cpu_mem_ready;
    (* keep *) wire [31:0] cpu_mem_addr;
    (* keep *) wire [31:0] cpu_mem_wdata;
    (* keep *) wire [3:0]  cpu_mem_wstrb;
    (* keep *) wire [31:0] cpu_mem_rdata;
    (* keep *) wire        cpu_trap;

    picorv32 #(
        .ENABLE_COUNTERS   (1),
        .ENABLE_REGS_16_31 (1),
        .ENABLE_MUL        (0),
        .ENABLE_DIV        (0),
        .COMPRESSED_ISA    (0),
        .BARREL_SHIFTER    (0),
        .TWO_STAGE_SHIFT   (1),
        .CATCH_MISALIGN    (1),
        .CATCH_ILLINSN     (1),
        .PROGADDR_RESET    (32'h0000_0000),
        .STACKADDR         (32'h0001_00FC)
    ) u_cpu (
        .clk        (clk),
        .resetn     (resetn),
        .trap       (cpu_trap),
        .mem_valid  (cpu_mem_valid),
        .mem_instr  (cpu_mem_instr),
        .mem_ready  (cpu_mem_ready),
        .mem_addr   (cpu_mem_addr),
        .mem_wdata  (cpu_mem_wdata),
        .mem_wstrb  (cpu_mem_wstrb),
        .mem_rdata  (cpu_mem_rdata),
        .pcpi_wr    (1'b0),
        .pcpi_rd    (32'h0),
        .pcpi_wait  (1'b0),
        .pcpi_ready (1'b0),
        .irq        (32'h0)
    );

    // ------------------------------------------------------------------
    // Custom 5-State CPU-to-AXI4-Lite Bridge FSM
    // ------------------------------------------------------------------
    localparam [2:0] ST_IDLE  = 3'd0,
                     ST_WR_AW = 3'd1,
                     ST_WR_B  = 3'd2,
                     ST_RD_AR = 3'd3,
                     ST_RD_R  = 3'd4;

    (* keep *) reg [2:0]  b_state;
    (* keep *) reg [31:0] m_axi_awaddr;
    (* keep *) reg        m_axi_awvalid;
    wire                  m_axi_awready;
    (* keep *) reg [31:0] m_axi_wdata;
    (* keep *) reg [3:0]  m_axi_wstrb_r;
    (* keep *) reg        m_axi_wvalid;
    wire                  m_axi_wready;
    wire [1:0]            m_axi_bresp;
    wire                  m_axi_bvalid;
    (* keep *) reg        m_axi_bready;
    (* keep *) reg [31:0] m_axi_araddr;
    (* keep *) reg        m_axi_arvalid;
    wire                  m_axi_arready;
    wire [31:0]           m_axi_rdata;
    wire [1:0]            m_axi_rresp;
    wire                  m_axi_rvalid;
    (* keep *) reg        m_axi_rready;

    reg        ready_r;
    reg [31:0] rdata_r;

    assign cpu_mem_ready = ready_r;
    assign cpu_mem_rdata = rdata_r;

    always @(posedge clk) begin
        if (reset) begin
            b_state       <= ST_IDLE;
            m_axi_awaddr  <= 32'h0;
            m_axi_awvalid <= 1'b0;
            m_axi_wdata   <= 32'h0;
            m_axi_wstrb_r <= 4'h0;
            m_axi_wvalid  <= 1'b0;
            m_axi_bready  <= 1'b0;
            m_axi_araddr  <= 32'h0;
            m_axi_arvalid <= 1'b0;
            m_axi_rready  <= 1'b0;
            ready_r       <= 1'b0;
            rdata_r       <= 32'h0;
        end else begin
            ready_r <= 1'b0; // Single-cycle completion pulse

            case (b_state)
                ST_IDLE: begin
                    if (cpu_mem_valid && !ready_r) begin
                        if (|cpu_mem_wstrb) begin
                            m_axi_awaddr  <= cpu_mem_addr;
                            m_axi_awvalid <= 1'b1;
                            m_axi_wdata   <= cpu_mem_wdata;
                            m_axi_wstrb_r <= cpu_mem_wstrb;
                            m_axi_wvalid  <= 1'b1;
                            m_axi_bready  <= 1'b1;
                            b_state       <= ST_WR_AW;
                        end else begin
                            m_axi_araddr  <= cpu_mem_addr;
                            m_axi_arvalid <= 1'b1;
                            b_state       <= ST_RD_AR;
                        end
                    end
                end

                ST_WR_AW: begin
                    if (m_axi_awvalid && m_axi_awready) m_axi_awvalid <= 1'b0;
                    if (m_axi_wvalid  && m_axi_wready)  m_axi_wvalid  <= 1'b0;

                    if (m_axi_bvalid && m_axi_bready &&
                        (!m_axi_awvalid || m_axi_awready) &&
                        (!m_axi_wvalid  || m_axi_wready)) begin
                        m_axi_bready <= 1'b0;
                        ready_r      <= 1'b1;
                        b_state      <= ST_IDLE;
                    end else if ((!m_axi_awvalid || m_axi_awready) &&
                                 (!m_axi_wvalid  || m_axi_wready)) begin
                        b_state <= ST_WR_B;
                    end
                end

                ST_WR_B: begin
                    if (m_axi_bvalid && m_axi_bready) begin
                        m_axi_bready <= 1'b0;
                        ready_r      <= 1'b1;
                        b_state      <= ST_IDLE;
                    end
                end

                ST_RD_AR: begin
                    if (m_axi_arvalid && m_axi_arready) begin
                        m_axi_arvalid <= 1'b0;
                        m_axi_rready  <= 1'b1;
                        b_state       <= ST_RD_R;
                    end
                end

                ST_RD_R: begin
                    if (m_axi_rvalid && m_axi_rready) begin
                        rdata_r      <= m_axi_rdata;
                        m_axi_rready <= 1'b0;
                        ready_r      <= 1'b1;
                        b_state      <= ST_IDLE;
                    end
                end

                default: b_state <= ST_IDLE;
            endcase
        end
    end

    // Slave interconnect wires
    wire [31:0] s0_awaddr, s0_wdata, s0_araddr, s0_rdata;
    wire [3:0]  s0_wstrb; wire [1:0] s0_bresp, s0_rresp;
    wire s0_awvalid, s0_awready, s0_wvalid, s0_wready, s0_bvalid, s0_bready, s0_arvalid, s0_arready, s0_rvalid, s0_rready;

    wire [31:0] s1_awaddr, s1_wdata, s1_araddr, s1_rdata;
    wire [3:0]  s1_wstrb; wire [1:0] s1_bresp, s1_rresp;
    wire s1_awvalid, s1_awready, s1_wvalid, s1_wready, s1_bvalid, s1_bready, s1_arvalid, s1_arready, s1_rvalid, s1_rready;

    wire [31:0] s2_awaddr, s2_wdata, s2_araddr, s2_rdata;
    wire [3:0]  s2_wstrb; wire [1:0] s2_bresp, s2_rresp;
    wire s2_awvalid, s2_awready, s2_wvalid, s2_wready, s2_bvalid, s2_bready, s2_arvalid, s2_arready, s2_rvalid, s2_rready;

    axi_lite_interconnect u_interconnect (
        .clk(clk), .reset(reset),
        .m_axi_awaddr(m_axi_awaddr), .m_axi_awvalid(m_axi_awvalid), .m_axi_awready(m_axi_awready),
        .m_axi_wdata(m_axi_wdata),   .m_axi_wstrb(m_axi_wstrb_r),   .m_axi_wvalid(m_axi_wvalid),   .m_axi_wready(m_axi_wready),
        .m_axi_bresp(m_axi_bresp),   .m_axi_bvalid(m_axi_bvalid),   .m_axi_bready(m_axi_bready),
        .m_axi_araddr(m_axi_araddr), .m_axi_arvalid(m_axi_arvalid), .m_axi_arready(m_axi_arready),
        .m_axi_rdata(m_axi_rdata),   .m_axi_rresp(m_axi_rresp),     .m_axi_rvalid(m_axi_rvalid),   .m_axi_rready(m_axi_rready),

        .s0_axi_awaddr(s0_awaddr), .s0_axi_awvalid(s0_awvalid), .s0_axi_awready(s0_awready),
        .s0_axi_wdata(s0_wdata),   .s0_axi_wstrb(s0_wstrb),     .s0_axi_wvalid(s0_wvalid),   .s0_axi_wready(s0_wready),
        .s0_axi_bresp(s0_bresp),   .s0_axi_bvalid(s0_bvalid),   .s0_axi_bready(s0_bready),
        .s0_axi_araddr(s0_araddr), .s0_axi_arvalid(s0_arvalid), .s0_axi_arready(s0_arready),
        .s0_axi_rdata(s0_rdata),   .s0_axi_rresp(s0_rresp),     .s0_axi_rvalid(s0_rvalid),   .s0_axi_rready(s0_rready),

        .s1_axi_awaddr(s1_awaddr), .s1_axi_awvalid(s1_awvalid), .s1_axi_awready(s1_awready),
        .s1_axi_wdata(s1_wdata),   .s1_axi_wstrb(s1_wstrb),     .s1_axi_wvalid(s1_wvalid),   .s1_axi_wready(s1_wready),
        .s1_axi_bresp(s1_bresp),   .s1_axi_bvalid(s1_bvalid),   .s1_axi_bready(s1_bready),
        .s1_axi_araddr(s1_araddr), .s1_axi_arvalid(s1_arvalid), .s1_axi_arready(s1_arready),
        .s1_axi_rdata(s1_rdata),   .s1_axi_rresp(s1_rresp),     .s1_axi_rvalid(s1_rvalid),   .s1_axi_rready(s1_rready),

        .s2_axi_awaddr(s2_awaddr), .s2_axi_awvalid(s2_awvalid), .s2_axi_awready(s2_awready),
        .s2_axi_wdata(s2_wdata),   .s2_axi_wstrb(s2_wstrb),     .s2_axi_wvalid(s2_wvalid),   .s2_axi_wready(s2_wready),
        .s2_axi_bresp(s2_bresp),   .s2_axi_bvalid(s2_bvalid),   .s2_axi_bready(s2_bready),
        .s2_axi_araddr(s2_araddr), .s2_axi_arvalid(s2_arvalid), .s2_axi_arready(s2_arready),
        .s2_axi_rdata(s2_rdata),   .s2_axi_rresp(s2_rresp),     .s2_axi_rvalid(s2_rvalid),   .s2_axi_rready(s2_rready)
    );

    rom #(.MEM_DEPTH(2048)) u_rom (
        .clk(clk), .reset(reset),
        .s_axi_awaddr(s0_awaddr), .s_axi_awvalid(s0_awvalid), .s_axi_awready(s0_awready),
        .s_axi_wdata(s0_wdata),   .s_axi_wstrb(s0_wstrb),     .s_axi_wvalid(s0_wvalid),   .s_axi_wready(s0_wready),
        .s_axi_bresp(s0_bresp),   .s_axi_bvalid(s0_bvalid),   .s_axi_bready(s0_bready),
        .s_axi_araddr(s0_araddr), .s_axi_arvalid(s0_arvalid), .s_axi_arready(s0_arready),
        .s_axi_rdata(s0_rdata),   .s_axi_rresp(s0_rresp),     .s_axi_rvalid(s0_rvalid),   .s_axi_rready(s0_rready)
    );

    sram #(.MEM_DEPTH(64)) u_sram (
        .clk(clk), .reset(reset),
        .s_axi_awaddr(s1_awaddr), .s_axi_awvalid(s1_awvalid), .s_axi_awready(s1_awready),
        .s_axi_wdata(s1_wdata),   .s_axi_wstrb(s1_wstrb),     .s_axi_wvalid(s1_wvalid),   .s_axi_wready(s1_wready),
        .s_axi_bresp(s1_bresp),   .s_axi_bvalid(s1_bvalid),   .s_axi_bready(s1_bready),
        .s_axi_araddr(s1_araddr), .s_axi_arvalid(s1_arvalid), .s_axi_arready(s1_arready),
        .s_axi_rdata(s1_rdata),   .s_axi_rresp(s1_rresp),     .s_axi_rvalid(s1_rvalid),   .s_axi_rready(s1_rready)
    );

    uart_axi #(
        .CLK_FREQ  (50_000_000),
        .BAUD_RATE (115_200)
    ) u_uart (
        .clk(clk), .reset(reset),
        .s_axi_awaddr(s2_awaddr), .s_axi_awvalid(s2_awvalid), .s_axi_awready(s2_awready),
        .s_axi_wdata(s2_wdata),   .s_axi_wstrb(s2_wstrb),     .s_axi_wvalid(s2_wvalid),   .s_axi_wready(s2_wready),
        .s_axi_bresp(s2_bresp),   .s_axi_bvalid(s2_bvalid),   .s_axi_bready(s2_bready),
        .s_axi_araddr(s2_araddr), .s_axi_arvalid(s2_arvalid), .s_axi_arready(s2_arready),
        .s_axi_rdata(s2_rdata),   .s_axi_rresp(s2_rresp),     .s_axi_rvalid(s2_rvalid),   .s_axi_rready(s2_rready),
        .tx_out(uart_tx),
        .uart_rx(uart_rx)
    );
endmodule
