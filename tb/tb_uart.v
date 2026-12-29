`timescale 1ns/1ps

module tb_uart;
    reg        clk;
    reg        reset;
    reg  [7:0] tx_data;
    reg        tx_valid;
    wire       tx_ready;
    wire       serial_line;
    wire [7:0] rx_data;
    wire       rx_valid;

    uart_tx #(.CLK_FREQ(50_000_000), .BAUD_RATE(115_200)) u_tx (
        .clk(clk), .reset(reset),
        .data(tx_data), .valid(tx_valid), .ready(tx_ready), .tx(serial_line)
    );

    uart_rx #(.CLK_FREQ(50_000_000), .BAUD_RATE(115_200)) u_rx (
        .clk(clk), .reset(reset),
        .rx(serial_line), .data_out(rx_data), .data_valid(rx_valid)
    );

    always #10 clk = ~clk;

    task test_byte(input [7:0] b);
        begin
            wait (tx_ready);
            @(posedge clk);
            tx_data  <= b;
            tx_valid <= 1'b1;
            @(posedge clk);
            tx_valid <= 1'b0;

            @(posedge rx_valid);
            if (rx_data === b)
                $display("[UART TB] Sent 0x%02h ('%c') -> Received 0x%02h ('%c') PASS", b, b, rx_data, rx_data);
            else begin
                $display("[UART TB] FAIL: Sent 0x%02h, Got 0x%02h", b, rx_data);
                $fatal(1);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_uart.fst");
        $dumpvars(0, tb_uart);

        clk      = 1'b0;
        reset    = 1'b1;
        tx_data  = 8'h00;
        tx_valid = 1'b0;

        repeat (5) @(posedge clk);
        reset = 1'b0;

        test_byte("H");
        test_byte("i");
        test_byte("!");

        $display("[UART TB] ALL PASS");
        $finish;
    end
endmodule
