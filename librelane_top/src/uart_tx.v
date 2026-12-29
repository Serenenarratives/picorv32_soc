module uart_tx #(
    parameter integer CLK_FREQ  = 50_000_000,
    parameter integer BAUD_RATE = 115_200
) (
    input  wire       clk,
    input  wire       reset,
    input  wire [7:0] data,
    input  wire       valid,
    output wire       ready,
    output reg        tx
);
    localparam integer CLKS_PER_BIT = CLK_FREQ / BAUD_RATE; // 434
    localparam [15:0]  CNT_MAX      = CLKS_PER_BIT - 1;

    localparam [1:0] IDLE  = 2'd0,
                     START = 2'd1,
                     DATA  = 2'd2,
                     STOP  = 2'd3;

    reg [1:0]  state;
    reg [15:0] clk_cnt;
    reg [2:0]  bit_cnt;
    reg [7:0]  shift_reg;

    assign ready = (state == IDLE);

    always @(posedge clk) begin
        if (reset) begin
            state     <= IDLE;
            clk_cnt   <= 16'd0;
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
            tx        <= 1'b1; // Idle HIGH
        end else begin
            case (state)
                IDLE: begin
                    tx      <= 1'b1;
                    clk_cnt <= 16'd0;
                    bit_cnt <= 3'd0;
                    if (valid) begin
                        shift_reg <= data;
                        tx        <= 1'b0; // Drive start bit
                        state     <= START;
                    end
                end

                START: begin
                    if (clk_cnt == CNT_MAX) begin
                        clk_cnt <= 16'd0;
                        tx      <= shift_reg[0]; // D0 (LSB first)
                        state   <= DATA;
                    end else begin
                        clk_cnt <= clk_cnt + 16'd1;
                    end
                end

                DATA: begin
                    if (clk_cnt == CNT_MAX) begin
                        clk_cnt <= 16'd0;
                        if (bit_cnt == 3'd7) begin
                            tx    <= 1'b1; // Stop bit
                            state <= STOP;
                        end else begin
                            bit_cnt   <= bit_cnt + 3'd1;
                            tx        <= shift_reg[1];
                            shift_reg <= {1'b0, shift_reg[7:1]};
                        end
                    end else begin
                        clk_cnt <= clk_cnt + 16'd1;
                    end
                end

                STOP: begin
                    if (clk_cnt == CNT_MAX) begin
                        clk_cnt <= 16'd0;
                        tx      <= 1'b1;
                        state   <= IDLE;
                    end else begin
                        clk_cnt <= clk_cnt + 16'd1;
                    end
                end

                default: begin
                    state <= IDLE;
                    tx    <= 1'b1;
                end
            endcase
        end
    end
endmodule
