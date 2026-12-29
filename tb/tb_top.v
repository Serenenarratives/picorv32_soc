`timescale 1ns/1ps

`ifndef GREET_COUNT
`define GREET_COUNT 10
`endif

module tb_top;
    localparam integer BAUD_FULL = 1_000_000_000 / 115_200;     // 8680 ns
    localparam integer BAUD_HALF = 1_000_000_000 / 115_200 / 2; // 4340 ns
    localparam [8*26-1:0] GREET  = "Hello Deepak from Nielit!\n";

    reg  clk;
    reg  reset;
    wire uart_tx_pin;
    reg  uart_rx_pin;

    top u_dut (
        .clk     (clk),
        .reset   (reset),
        .uart_tx (uart_tx_pin),
        .uart_rx (uart_rx_pin)
    );

    // 1. 50 MHz system clock (20 ns period)
    always #10 clk = ~clk;

    // 64-byte monitor FIFO (independent read pointers avoid race conditions)
    reg [7:0] rx_fifo [0:63];
    integer   rx_wr_ptr;
    integer   log_rd_ptr;
    integer   seq_rd_ptr;

    task send_uart_byte(input [7:0] b);
        integer i;
        begin
            uart_rx_pin = 1'b0;     // Start bit
            #(BAUD_FULL);
            for (i = 0; i < 8; i = i + 1) begin
                uart_rx_pin = b[i]; // LSB first
                #(BAUD_FULL);
            end
            uart_rx_pin = 1'b1;     // Stop bit
            #(BAUD_FULL);
        end
    endtask

    // Waveform dump & reset sequence
    initial begin
        $dumpfile("tb_top.fst");
        $dumpvars(0, tb_top);

        clk         = 1'b0;
        reset       = 1'b1;
        uart_rx_pin = 1'b1; // Idle HIGH
        rx_wr_ptr   = 0;
        log_rd_ptr  = 0;
        seq_rd_ptr  = 0;

        $display("-----------------------------------------");
        $display("UART SoC Simulation Started (Icarus Verilog)");
        $display("Target Greetings: %0d", `GREET_COUNT);
        $display("-----------------------------------------");

        repeat (10) @(posedge clk);
        reset = 1'b0;
    end

    // 2. UART TX Monitor: serial bitstream -> FIFO
    initial begin : uart_monitor
        reg [7:0] mon_byte;
        integer   bit_i;
        @(negedge reset);
        $display("[TB] UART Monitor Started");
        forever begin
            @(negedge uart_tx_pin);
            #(BAUD_HALF);
            if (uart_tx_pin === 1'b0) begin
                for (bit_i = 0; bit_i < 8; bit_i = bit_i + 1) begin
                    #(BAUD_FULL);
                    mon_byte[bit_i] = uart_tx_pin;
                end
                #(BAUD_FULL); // Skip stop bit
                rx_fifo[rx_wr_ptr[5:0]] = mon_byte;
                rx_wr_ptr = rx_wr_ptr + 1;
            end
        end
    end

    // 3. Independent Byte Logger
    initial begin : byte_logger
        reg [7:0] ch;
        forever begin
            @(posedge clk);
            if (log_rd_ptr != rx_wr_ptr) begin
                ch = rx_fifo[log_rd_ptr[5:0]];
                log_rd_ptr = log_rd_ptr + 1;
                if (ch == 8'h0A)
                    $display("[TB] RX byte: <LF>");
                else
                    $display("[TB] RX byte: %c", ch);
            end
        end
    end

    // 4. Test Sequencer: verify greetings + PING echo
    initial begin : test_seq
        integer    greet_count;
        integer    match_idx;
        integer    echo_idx;
        reg [7:0]  ch;
        reg [7:0]  expected_ch;
        reg [31:0] echo_buf;

        greet_count = 0;
        match_idx   = 0;
        echo_buf    = 32'h0;

        @(negedge reset);

        while (greet_count < `GREET_COUNT) begin
            @(posedge clk);
            if (seq_rd_ptr != rx_wr_ptr) begin
                ch          = rx_fifo[seq_rd_ptr[5:0]];
                seq_rd_ptr  = seq_rd_ptr + 1;
                expected_ch = GREET[(25 - match_idx) * 8 +: 8];
                if (ch == expected_ch) begin
                    if (match_idx == 25) begin
                        greet_count = greet_count + 1;
                        match_idx   = 0;
                        $display("[TB] Greeting message count = %0d", greet_count);
                    end else begin
                        match_idx = match_idx + 1;
                    end
                end else begin
                    match_idx = 0;
                end
            end
        end

        $display("=========================================");
        $display("%0d GREETING MESSAGE(S) RECEIVED", greet_count);
        $display("UART OUTPUT VERIFIED");
        $display("=========================================");

        #(BAUD_FULL * 2);
        seq_rd_ptr = rx_wr_ptr; // Flush before echo test
        $display("[TB] FIFO flushed - sending command: PING");

        send_uart_byte("P");
        send_uart_byte("I");
        send_uart_byte("N");
        send_uart_byte("G");

        echo_idx = 0;
        while (echo_idx < 4) begin
            @(posedge clk);
            if (seq_rd_ptr != rx_wr_ptr) begin
                echo_buf[(3 - echo_idx) * 8 +: 8] = rx_fifo[seq_rd_ptr[5:0]];
                seq_rd_ptr = seq_rd_ptr + 1;
                echo_idx   = echo_idx + 1;
            end
        end

        if (echo_buf == "PING") begin
            $display("=========================================");
            $display("TEST PASSED");
            $display("Echo received: %s", echo_buf);
            $display("=========================================");
        end else begin
            $display("[TB] TEST FAILED - Expected PING, got 0x%08h", echo_buf);
            $fatal(1);
        end
        $finish;
    end

    // Watchdog timeout (40 ms simulated time)
    initial begin
        #40_000_000;
        $display("[TB] ERROR: Simulation TIMEOUT");
        $fatal(1);
    end
endmodule
