module uart_axi #(
    parameter integer CLK_FREQ  = 50_000_000,
    parameter integer BAUD_RATE = 115_200
) (
    input  wire        clk,
    input  wire        reset,

    // AXI4-Lite Slave interface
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
    input  wire        s_axi_rready,

    // tx_out avoids Yosys scope collision with submodule type uart_tx
    output wire        tx_out,
    input  wire        uart_rx
);
    reg        aw_got;
    reg        w_got;
    reg [31:0] aw_addr_r;
    reg [7:0]  w_byte;
    reg        b_vld;

    reg [7:0]  buf_data;
    reg        buf_valid;

    reg [7:0]  tx_data;
    reg        tx_valid;
    wire       tx_ready;

    wire [7:0] rx_data_out;
    wire       rx_data_valid;
    reg  [7:0] rx_buf_data;
    reg        rx_buf_valid;

    reg        r_vld;
    reg [31:0] r_data;

    // Hardware backpressure: stall AXI writes while TX buffer is occupied
    assign s_axi_awready = !aw_got && !buf_valid && !b_vld;
    assign s_axi_wready  = !w_got  && !buf_valid && !b_vld;
    assign s_axi_bvalid  = b_vld;
    assign s_axi_bresp   = 2'b00; // OKAY

    assign s_axi_arready = !r_vld;
    assign s_axi_rvalid  = r_vld;
    assign s_axi_rdata   = r_data;
    assign s_axi_rresp   = 2'b00; // OKAY

    uart_tx #(
        .CLK_FREQ  (CLK_FREQ),
        .BAUD_RATE (BAUD_RATE)
    ) u_tx (
        .clk   (clk),
        .reset (reset),
        .data  (tx_data),
        .valid (tx_valid),
        .ready (tx_ready),
        .tx    (tx_out)
    );

    uart_rx #(
        .CLK_FREQ  (CLK_FREQ),
        .BAUD_RATE (BAUD_RATE)
    ) u_rx (
        .clk        (clk),
        .reset      (reset),
        .rx         (uart_rx),
        .data_out   (rx_data_out),
        .data_valid (rx_data_valid)
    );

    always @(posedge clk) begin
        if (reset) begin
            aw_got       <= 1'b0;
            w_got        <= 1'b0;
            aw_addr_r    <= 32'h0;
            w_byte       <= 8'h0;
            b_vld        <= 1'b0;
            buf_data     <= 8'h0;
            buf_valid    <= 1'b0;
            tx_data      <= 8'h0;
            tx_valid     <= 1'b0;
            rx_buf_data  <= 8'h0;
            rx_buf_valid <= 1'b0;
            r_vld        <= 1'b0;
            r_data       <= 32'h0;
        end else begin
            tx_valid <= 1'b0;

            // Write Address handshake
            if (s_axi_awvalid && s_axi_awready) begin
                aw_got    <= 1'b1;
                aw_addr_r <= s_axi_awaddr;
            end

            // Write Data handshake (WSTRB byte-lane select)
            if (s_axi_wvalid && s_axi_wready) begin
                w_got <= 1'b1;
                if      (s_axi_wstrb[0]) w_byte <= s_axi_wdata[ 7: 0];
                else if (s_axi_wstrb[1]) w_byte <= s_axi_wdata[15: 8];
                else if (s_axi_wstrb[2]) w_byte <= s_axi_wdata[23:16];
                else                     w_byte <= s_axi_wdata[31:24];
            end

            // Commit byte to TX buffer once both AW & W completed
            if (aw_got && w_got && !b_vld && !buf_valid) begin
                if (aw_addr_r[3:0] == 4'h0) begin
                    buf_data  <= w_byte;
                    buf_valid <= 1'b1;
                end
                aw_got <= 1'b0;
                w_got  <= 1'b0;
                b_vld  <= 1'b1;
            end

            // Write Response handshake
            if (b_vld && s_axi_bready) begin
                b_vld <= 1'b0;
            end

            // Drain 1-byte buffer into uart_tx
            if (tx_ready && buf_valid && !tx_valid) begin
                tx_data   <= buf_data;
                tx_valid  <= 1'b1;
                buf_valid <= 1'b0;
            end

            // Read channel
            if (s_axi_arvalid && s_axi_arready) begin
                r_vld <= 1'b1;
                if (s_axi_araddr[3:0] == 4'h8) begin
                    r_data <= {30'b0, rx_buf_valid, 1'b0};        // STATUS (bit[1])
                end else if (s_axi_araddr[3:0] == 4'h4) begin
                    r_data       <= {23'b0, rx_buf_valid, rx_buf_data}; // RX DATA
                    rx_buf_valid <= 1'b0;
                end else begin
                    r_data <= 32'h0;
                end
            end else if (r_vld && s_axi_rready) begin
                r_vld <= 1'b0;
            end

            // Latch newly received RX byte (takes priority over read-clear)
            if (rx_data_valid) begin
                rx_buf_data  <= rx_data_out;
                rx_buf_valid <= 1'b1;
            end
        end
    end
endmodule
