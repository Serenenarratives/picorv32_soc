module uart_rx #(
    parameter integer CLK_FREQ  = 50_000_000,
    parameter integer BAUD_RATE = 115_200
) (
    input  wire       clk,
    input  wire       reset,
    input  wire       rx,
    output reg  [7:0] data_out,
    output reg        data_valid
);
    localparam integer CLKS_PER_BIT  = CLK_FREQ / BAUD_RATE; // 434
    localparam integer CLKS_HALF_BIT = CLKS_PER_BIT / 2;     // 217
    localparam [15:0]  FULL_MAX      = CLKS_PER_BIT  - 1;
    localparam [15:0]  HALF_MAX      = CLKS_HALF_BIT - 1;

    localparam [1:0] IDLE  = 2'd0,
                     START = 2'd1,
                     DATA  = 2'd2,
                     STOP  = 2'd3;

    // 2-FF synchronizer (reset to 1'b1 idle HIGH to prevent false start)
    reg rx_sync0;
    reg rx_sync1;
    wire rx_s = rx_sync1;

    always @(posedge clk) begin
        if (reset) begin
            rx_sync0 <= 1'b1;
            rx_sync1 <= 1'b1;
        end else begin
            rx_sync0 <= rx;
            rx_sync1 <= rx_sync0;
        end
    end

    reg [1:0]  state;
    reg [15:0] clk_cnt;
    reg [2:0]  bit_cnt;
    reg [7:0]  shift_reg;

    always @(posedge clk) begin
        if (reset) begin
            state      <= IDLE;
            clk_cnt    <= 16'd0;
            bit_cnt    <= 3'd0;
            shift_reg  <= 8'd0;
            data_out   <= 8'd0;
            data_valid <= 1'b0;
        end else begin
            data_valid <= 1'b0; // Single-cycle pulse

            case (state)
                IDLE: begin
                    clk_cnt <= 16'd0;
                    bit_cnt <= 3'd0;
                    if (!rx_s) begin
                        state <= START;
                    end
                end

                START: begin
                    if (clk_cnt == HALF_MAX) begin
                        clk_cnt <= 16'd0;
                        if (!rx_s) begin
                            state <= DATA; // Valid start bit at mid-bit
                        end else begin
                            state <= IDLE; // Glitch rejected
                        end
                    end else begin
                        clk_cnt <= clk_cnt + 16'd1;
                    end
                end

                DATA: begin
                    if (clk_cnt == FULL_MAX) begin
                        clk_cnt   <= 16'd0;
                        shift_reg <= {rx_s, shift_reg[7:1]}; // LSB first
                        if (bit_cnt == 3'd7) begin
                            state <= STOP;
                        end else begin
                            bit_cnt <= bit_cnt + 3'd1;
                        end
                    end else begin
                        clk_cnt <= clk_cnt + 16'd1;
                    end
                end

                STOP: begin
                    if (clk_cnt == FULL_MAX) begin
                        clk_cnt <= 16'd0;
                        if (rx_s) begin
                            data_out   <= shift_reg;
                            data_valid <= 1'b1;
                        end
                        state <= IDLE;
                    end else begin
                        clk_cnt <= clk_cnt + 16'd1;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
