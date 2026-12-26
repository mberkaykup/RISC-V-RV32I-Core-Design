`timescale 1ns / 1ps
// =============================================================================
// tb_soc.v - System-level testbench
// Loads a compiled program (imem.mem / dmem.mem), runs the SoC until the
// program writes to TOHOST, prints everything the program sends to the UART,
// and reports PASS/FAIL plus the cycle count.
//   TOHOST == 1          -> PASS
//   TOHOST == (n<<1)|1   -> FAIL in test n
// =============================================================================
module tb_soc;

    parameter IMEM_INIT  = "imem.mem";
    parameter DMEM_INIT  = "dmem.mem";
    parameter MAX_CYCLES = 5_000_000;

    reg clk = 0, rst = 1;
    always #20 clk = ~clk;                 // 25 MHz

    wire [15:0] led;
    wire        uart_tx, uart_wr, tohost_valid;
    wire [7:0]  uart_byte;
    wire [31:0] tohost_data, pc;

    soc_top #(.IMEM_INIT(IMEM_INIT), .DMEM_INIT(DMEM_INIT),
              .CLKS_PER_BIT(4)) dut (      // fast UART for simulation
        .i_clk(clk), .i_rst(rst), .o_led(led), .o_uart_tx(uart_tx),
        .o_uart_wr(uart_wr), .o_uart_byte(uart_byte),
        .o_tohost_valid(tohost_valid), .o_tohost_data(tohost_data), .o_pc(pc));

    integer cycles = 0;

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("tb_soc.vcd");
            $dumpvars(0, tb_soc);
        end
        repeat (3) @(posedge clk);
        rst <= 0;
    end

    always @(posedge clk) if (!rst) begin
        cycles = cycles + 1;

        if (uart_wr) $write("%c", uart_byte);

        if (tohost_valid) begin
            if (tohost_data == 32'd1)
                $display("\n*** PASS *** (%0d cycles)", cycles);
            else
                $display("\n*** FAIL *** test #%0d (tohost=%h, pc=%h, %0d cycles)",
                         tohost_data >> 1, tohost_data, pc, cycles);
            $finish;
        end

        if (cycles >= MAX_CYCLES) begin
            $display("\n*** TIMEOUT *** after %0d cycles, pc=%h", cycles, pc);
            $finish;
        end
    end

endmodule
