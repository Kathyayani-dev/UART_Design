# code for Uart_top_tb
  ...
  `timescale 1ns/1ps

module UART_TOP_TB;

      // COMMON CLOCK
        reg pclk;
    always #5 pclk = ~pclk;

        // UART A SIGNALS
    reg         presetn_a;
    reg  [5:0]  paddr_a;
    reg  [31:0] pwdata_a;
    wire [31:0] prdata_a;
    reg         pwrite_a;
    reg         penable_a;
    reg         psel_a;
    wire        pready_a;
    wire        pslverr_a;
    wire        irq_a;
    wire        txd_a;
    reg         rxd_a;

        // UART B SIGNALS
        reg         presetn_b;
    reg  [5:0]  paddr_b;
    reg  [31:0] pwdata_b;
    wire [31:0] prdata_b;
    reg         pwrite_b;
    reg         penable_b;
    reg         psel_b;
    wire        pready_b;
    wire        pslverr_b;
    wire        irq_b;
    wire        txd_b;
    reg         rxd_b;

        // UART INSTANCES
        UART_TOP UART_A (
        .PCLK(pclk),
        .PRESETn(presetn_a),
        .PSEL(psel_a),
         .PWRITE(pwrite_a),
        .PENABLE(penable_a),
        .PADDR(paddr_a),
        .PWDATA(pwdata_a),
        .PRDATA(prdata_a),
        .PREADY(pready_a),
        .PSLVERR(pslverr_a),
        .RXD(rxd_a),
        .TXD(txd_a),
        .IRQ(irq_a)
    );

    UART_TOP UART_B (
        .PCLK(pclk),
        .PRESETn(presetn_b),
        .PSEL(psel_b),
        .PWRITE(pwrite_b),
        .PENABLE(penable_b),
        .PADDR(paddr_b),
        .PWDATA(pwdata_b),
        .PRDATA(prdata_b),
        .PREADY(pready_b),
        .PSLVERR(pslverr_b),
        .RXD(rxd_b),
        .TXD(txd_b),
        .IRQ(irq_b)
    );


    // CROSS CONNECTION (FULL DUPLEX)

    always @(posedge pclk) begin
        rxd_a <= txd_b;
        rxd_b <= txd_a;
    end

        // APB TASKS

   task apb_write_A(input [5:0] addr, input [31:0] data);
    begin
        @(posedge pclk);
        psel_a=1; pwrite_a=1; penable_a=0;
        paddr_a=addr; pwdata_a=data;
        @(posedge pclk);
        penable_a=1;
        @(posedge pclk);
        psel_a=0; penable_a=0; pwrite_a=0;
    end
    endtask

    task apb_write_B(input [5:0] addr, input [31:0] data);
    begin
        @(posedge pclk);
        psel_b=1; pwrite_b=1; penable_b=0;
        paddr_b=addr; pwdata_b=data;
        @(posedge pclk);
        penable_b=1;
        @(posedge pclk);
        psel_b=0; penable_b=0; pwrite_b=0;
    end
    endtask

    task apb_read_A(input [5:0] addr);
    begin
        @(posedge pclk);
        psel_a=1; pwrite_a=0; penable_a=0;
        paddr_a=addr;
        @(posedge pclk);
        penable_a=1;
        @(posedge pclk);
        $display("UART A READ @%h = %h", addr, prdata_a);
        psel_a=0; penable_a=0;
    end
    endtask

   task apb_read_B(input [5:0] addr);
        begin
        @(posedge pclk);
        psel_b=1; pwrite_b=0; penable_b=0;
        paddr_b=addr;
        @(posedge pclk);
        penable_b=1;
        @(posedge pclk);
        $display("UART B READ @%h = %h", addr, prdata_b);
        psel_b=0; penable_b=0;
    end
    endtask

        initial begin

        // Initialize
        pclk=0;
        presetn_a=0; presetn_b=0;
        psel_a=0; psel_b=0;
        penable_a=0; penable_b=0;
        pwrite_a=0; pwrite_b=0;
        rxd_a=1; rxd_b=1;

        repeat(5) @(posedge pclk);
        presetn_a=1;
        presetn_b=1;

        // Configure both UARTs (8N1)

        apb_write_A(6'h0C, 32'h00000003);
        apb_write_A(6'h1C, 32'h00000004);
        apb_write_A(6'h20, 32'h00000000);

        apb_write_B(6'h0C, 32'h00000003);
        apb_write_B(6'h1C, 32'h00000004);
        apb_write_B(6'h20, 32'h00000000);

      // FULL DUPLEX SIMULTANEOUS TX

        apb_write_A(6'h00, 32'h000000A5); // A ? B
        apb_write_B(6'h00, 32'h0000005A); // B ? A

        #6000;

        // Read both sides
        apb_read_A(6'h00);
        apb_read_B(6'h00);

        #1000;
        $display("FULL DUPLEX TEST COMPLETE");
        $finish;
    end

endmodule

...                                                           
