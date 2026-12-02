# code for register_block_tb
...
  `timescale 1ns/1ps

module register_block_tb;

  // -------------------------
  // APB Signals
  // -------------------------
  reg PCLK;
  reg PRESETn;
  reg [5:0] PADDR;      // corrected to 6-bit
  reg [31:0] PWDATA;
  reg PWRITE;
  reg PENABLE;
  reg PSEL;

  wire [31:0] PRDATA;
  wire PREADY;
  wire PSLVERR;

  // -------------------------
  // Dummy Status Inputs (tie minimal required)
  // -------------------------
  reg  [4:0] tx_fifo_count = 0;
  reg        tx_fifo_empty = 1;
  reg        tx_fifo_full  = 0;
  reg        tx_busy       = 0;

  reg  [7:0] rx_data_out   = 8'hAA;
  reg        rx_idle       = 1;
  reg        rx_overrun    = 0;
  reg        parity_error  = 0;
  reg        framing_error = 0;
  reg        break_error   = 0;
  reg        time_out      = 0;

  reg  [4:0] rx_fifo_count = 0;
  reg        rx_fifo_empty = 1;
  reg        rx_fifo_full  = 0;
  reg        push_rx_fifo  = 0;

  wire tx_fifo_we;
  wire rx_fifo_re;

  // -------------------------
  // DUT
  // -------------------------
  register_block dut (
    .PCLK(PCLK),
    .PRESETn(PRESETn),
    .PSEL(PSEL),
    .PWRITE(PWRITE),
    .PENABLE(PENABLE),
    .PADDR(PADDR),
    .PWDATA(PWDATA),

    .tx_fifo_count(tx_fifo_count),
    .tx_fifo_empty(tx_fifo_empty),
    .tx_fifo_full(tx_fifo_full),
    .tx_busy(tx_busy),

    .rx_data_out(rx_data_out),
    .rx_idle(rx_idle),
    .rx_overrun(rx_overrun),
    .parity_error(parity_error),
    .framing_error(framing_error),
    .break_error(break_error),
    .time_out(time_out),

    .rx_fifo_count(rx_fifo_count),
    .rx_fifo_empty(rx_fifo_empty),
    .rx_fifo_full(rx_fifo_full),
    .push_rx_fifo(push_rx_fifo),

    .PRDATA(PRDATA),
    .PREADY(PREADY),
    .PSLVERR(PSLVERR),
    .tx_fifo_we(tx_fifo_we),
    .rx_fifo_re(rx_fifo_re)
  );

  // -------------------------
  // Clock
  // -------------------------
  initial begin
    PCLK = 0;
    forever #5 PCLK = ~PCLK;
  end

  // -------------------------
  // Reset
  // -------------------------
  initial begin
    PRESETn = 0;
    PSEL = 0;
    PENABLE = 0;
    PWRITE = 0;
    #20;
    PRESETn = 1;
  end

  // -------------------------
  // APB WRITE TASK
  // -------------------------
  task apb_write(input [5:0] addr, input [31:0] data);
    begin
      @(posedge PCLK);
      PSEL   = 1;
      PWRITE = 1;
      PADDR  = addr;
      PWDATA = data;
      PENABLE = 0;

      @(posedge PCLK);
      PENABLE = 1;

       @(posedge PCLK);
      PSEL = 0;
      PENABLE = 0;
      PWRITE = 0;
    end
  endtask

  // -------------------------
  // APB READ TASK
  // -------------------------
  task apb_read(input [5:0] addr);
    begin
      @(posedge PCLK);
      PSEL   = 1;
      PWRITE = 0;
      PADDR  = addr;
      PENABLE = 0;

      @(posedge PCLK);
      PENABLE = 1;

      @(posedge PCLK);
      $display("Read Addr=%h Data=%h", addr, PRDATA);

      PSEL = 0;
      PENABLE = 0;
    end
  endtask

  // -------------------------
  // Test Sequence
  // -------------------------
  initial begin
    @(posedge PRESETn);

    $display("==== REGISTER BLOCK TEST START ====");

     // Write LCR
    apb_write(6'h0C, 32'h00000083);
    apb_read(6'h0C);

    // Write DLL
    apb_write(6'h1C, 32'h0000001A);
    apb_read(6'h1C);

    // Write DLM
    apb_write(6'h20, 32'h00000000);
    apb_read(6'h20);

    // Write THR (TX)
    apb_write(6'h00, 32'h00000055);

    #10;
    if (tx_fifo_we)
      $display("TX FIFO WE asserted correctly");
    else
      $display("ERROR: tx_fifo_we not asserted");

    // Simulate RX data available
    rx_fifo_count = 1;
    rx_fifo_empty = 0;

    apb_read(6'h00);

    #10;
    if (rx_fifo_re)
      $display("RX FIFO RE asserted correctly");
    else
      $display("ERROR: rx_fifo_re not asserted");

    #100;
    $display("==== REGISTER BLOCK TEST DONE ====");
    $finish;
  end

endmodule
...
