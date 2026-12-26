`timescale 1ns / 1ps
// =============================================================================
// regfile_tb.v - Self-checking register file testbench
// Checks: write/read on all 31 registers through both ports, x0 stays 0,
// write-enable low blocks writes, writes only land on the clock edge.
// =============================================================================
module regfile_tb;

    reg         clk = 0;
    reg         we;
    reg  [4:0]  rs1, rs2, rd;
    reg  [31:0] wd;
    wire [31:0] r1, r2;

    integer errors = 0, tests = 0, i;

    regfile uut (.i_clk(clk), .i_we(we), .i_rs1_addr(rs1), .i_rs2_addr(rs2),
                 .i_rd_addr(rd), .i_rd_data(wd), .o_rs1_data(r1), .o_rs2_data(r2));

    always #5 clk = ~clk;

    task chk(input [31:0] got, input [31:0] exp, input [8*16-1:0] name);
        begin
            tests = tests + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("  [FAIL] %0s: got %h expected %h", name, got, exp);
            end
        end
    endtask

    initial begin
        $dumpfile("regfile_tb.vcd");
        $dumpvars(0, regfile_tb);
        $display("=== Register file testbench ===");
        we = 0; rs1 = 0; rs2 = 0; rd = 0; wd = 0;
        @(negedge clk);

        // write a unique pattern into x1..x31
        for (i = 1; i < 32; i = i + 1) begin
            we = 1; rd = i; wd = 32'hA5A5_0000 | i;
            @(negedge clk);
        end
        we = 0;

        // read back through both ports
        for (i = 1; i < 32; i = i + 1) begin
            rs1 = i; rs2 = 32 - i; #1;
            chk(r1, 32'hA5A5_0000 | i,        "rs1 readback");
            chk(r2, 32'hA5A5_0000 | (32 - i), "rs2 readback");
        end

        // x0 must ignore writes
        we = 1; rd = 0; wd = 32'hDEAD_BEEF; @(negedge clk); we = 0;
        rs1 = 0; rs2 = 0; #1;
        chk(r1, 32'd0, "x0 rs1");
        chk(r2, 32'd0, "x0 rs2");

        // we = 0 must block writes
        rd = 5; wd = 32'h1111_1111; we = 0; @(negedge clk);
        rs1 = 5; #1;
        chk(r1, 32'hA5A5_0005, "we=0 blocks");

        // data must not change before the clock edge
        rd = 7; wd = 32'h7777_7777; we = 1; rs1 = 7; #1;
        chk(r1, 32'hA5A5_0007, "before edge");
        @(negedge clk); we = 0; #1;
        chk(r1, 32'h7777_7777, "after edge");

        if (errors == 0) $display("REGFILE: ALL %0d TESTS PASSED", tests);
        else             $display("REGFILE: %0d / %0d TESTS FAILED", errors, tests);
        $finish;
    end

endmodule
