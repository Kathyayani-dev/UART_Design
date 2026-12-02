# code for receiver_top_tb
...
  `timescale 1ns/1ps

module receiver_top_tb;

    reg        pclk;
    reg        presetn;
    reg        rxd;
    reg        pop_rx_fifo;

    reg        start_dlc;
    reg [15:0] DIVISOR;
    wire       enable;

    reg  [7:0] LCR;

    wire       rx_idle;
    wire       rx_overrun;
    wire       parity_error;
    wire       framing_error;
    wire       break_error;
    wire       timeout_flag;
    wire [7:0] rx_fifo_out;
    wire [4:0] rx_fifo_count;
    wire       rx_fifo_full;
    wire       rx_fifo_empty;

    receiver_top DUT (
        .pclk(pclk),
        .presetn(presetn),
        .rxd(rxd),
        .pop_rx_fifo(pop_rx_fifo),
        .enable(enable),
        .LCR(LCR),
        .rx_idle(rx_idle),
        .rx_overrun(rx_overrun),
        .parity_error(parity_error),
        .framing_error(framing_error),
        .break_error(break_error),
        .timeout_flag(timeout_flag),
        .rx_fifo_out(rx_fifo_out),
        .rx_fifo_count(rx_fifo_count),
        .rx_fifo_full(rx_fifo_full),
        .rx_fifo_empty(rx_fifo_empty)
    );

    // Clock (50 MHz)
    always #10 pclk = ~pclk;

    // Internal Baud Generator
    reg [15:0] dlc;
    reg        en_reg;

    always @(posedge pclk) begin
        if (!presetn)
            dlc <= 16'd0;
        else if (start_dlc || dlc == 0)
            dlc <= DIVISOR - 1;
        else
            dlc <= dlc - 1;
    end

    always @(posedge pclk) begin
        if (!presetn)
            en_reg <= 0;
        else if (dlc == 0)
            en_reg <= 1;
        else
            en_reg <= 0;
    end

    assign enable = en_reg;

    // UART frame sender
    task send_uart_frame;
        input [7:0] data;
        integer i;
        reg parity_bit;
    begin
        // Start bit
        rxd = 0;
        repeat (16) @(posedge enable);

        // Data bits
        for (i = 0; i < 8; i = i + 1) begin
            rxd = data[i];
            repeat (16) @(posedge enable);
        end

        // Parity bit (odd)
        parity_bit = ^data;
        parity_bit = ~parity_bit;
        rxd = parity_bit;
        repeat (16) @(posedge enable);

        // 2 Stop bits
        rxd = 1;
        repeat (16) @(posedge enable);
        repeat (16) @(posedge enable);
    end
    endtask

    // MAIN TB
    initial begin
        pclk = 0;
        presetn = 0;
        rxd = 1;
        pop_rx_fifo = 0;

        DIVISOR = 16;      // oversampling 16x
        start_dlc = 1;

        // 8-bit, parity enable, odd, 2 stop bits
        LCR = 8'b00011111;

        #100 presetn = 1;
        #50  start_dlc = 0;

         // SEND 10101010 (0xaa)
        $display("Sending 10101010 (0xaa)...");
        send_uart_frame(8'haa);

        repeat (200) @(posedge pclk);

        pop_rx_fifo = 1; @(posedge pclk); pop_rx_fifo = 0;
        $display("Received: %b (%h)", rx_fifo_out, rx_fifo_out);

        #200 $stop;
    end

endmodule

...                                  
