# code for transmitted_top_tb
  ...
  `timescale 1ns/1ps

module transmitter_top_tb;

    reg         pclk;
    reg         presetn;
    reg         tx_fifo_push;
    reg  [7:0]  pwdata;
    reg  [7:0]  LCR;
    reg         enable;

    wire        TXD;
    wire        tx_fifo_empty;
    wire        tx_fifo_full;
    wire        busy;
    wire [4:0]  tx_fifo_count;

    // DUT instantiation
    transmitter_top DUT (
        .pclk(pclk),
        .presetn(presetn),
        .tx_fifo_push(tx_fifo_push),
        .enable(enable),
        .pwdata(pwdata),
        .LCR(LCR),
        .tx_fifo_empty(tx_fifo_empty),
        .tx_fifo_full(tx_fifo_full),
        .TXD(TXD),
        .busy(busy),
        .tx_fifo_count(tx_fifo_count)
    );

    // Clock generation: 20ns (50 MHz)
    initial begin
        pclk = 0;
        forever #10 pclk = ~pclk;
    end

    // Baud generator - generates 1-cycle enable pulse
    integer div_cnt;
    parameter DIVISOR = 16;     // 16 clock cycles per bit (slow enough for waveform)

      always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            div_cnt <= 0;
            enable  <= 0;
        end else begin
            if (div_cnt == DIVISOR-1) begin
                div_cnt <= 0;
                enable  <= 1;
            end else begin
                div_cnt <= div_cnt + 1;
                enable  <= 0;
            end
        end
    end


    task push_byte(input [7:0] din);
    begin
        @(posedge pclk);
        pwdata       = din;
        tx_fifo_push = 1;
        @(posedge pclk);
        tx_fifo_push = 0;
        pwdata       = 0;
    end
    endtask

    initial begin

        $dumpfile("transmitter_top_tb.vcd");
        $dumpvars(0, transmitter_top_tb);

        // Initial values
        presetn       = 0;
        tx_fifo_push  = 0;
        pwdata        = 0;

        // LCR = 8'b0000_1111
        //  - 8 data bits
         //  - parity enable
        //  - odd parity
        //  - 1 stop bit
        LCR = 8'b0000_0011;

        // apply reset
        #100;
        presetn = 1;


        #50;
        push_byte(8'b1100_1100);

        #20000;

        $display("Transmission Completed");

        $finish;
    end

endmodule
...
