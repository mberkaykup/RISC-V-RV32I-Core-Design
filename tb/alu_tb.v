`timescale 1ns / 1ps
// =============================================================================
// alu_tb.v - Self-checking ALU testbench
//  1) Directed tests for every operation, including edge cases
//     (overflow wrap, SLT vs SLTU, shift by 0/31, shift amount > 31).
//  2) 2000 random vectors compared against a behavioural reference model.
// Prints a PASS/FAIL summary; exit status is visible in the log.
// =============================================================================
`include "riscv_defines.vh"

module alu_tb;

    reg  [3:0]  op;
    reg  [31:0] a, b;
    wire [31:0] c;
    wire        zero;

    integer errors = 0;
    integer tests  = 0;

    alu uut (.i_alu_op(op), .i_a(a), .i_b(b), .o_c(c), .o_zero(zero));

    // ---- reference model --------------------------------------------------
    function [31:0] ref_alu(input [3:0] f_op, input [31:0] x, input [31:0] y);
        case (f_op)
            `OP_ALU_ADD : ref_alu = x + y;
            `OP_ALU_SUB : ref_alu = x - y;
            `OP_ALU_AND : ref_alu = x & y;
            `OP_ALU_OR  : ref_alu = x | y;
            `OP_ALU_XOR : ref_alu = x ^ y;
            `OP_ALU_SLT : ref_alu = {31'd0, $signed(x) < $signed(y)};
            `OP_ALU_SLTU: ref_alu = {31'd0, x < y};
            `OP_ALU_SLL : ref_alu = x << y[4:0];
            `OP_ALU_SRL : ref_alu = x >> y[4:0];
            `OP_ALU_SRA : ref_alu = $signed(x) >>> y[4:0];
            default     : ref_alu = 32'd0;
        endcase
    endfunction

    task check(input [3:0] t_op, input [31:0] t_a, input [31:0] t_b,
               input [31:0] expected, input [8*8-1:0] name);
        begin
            op = t_op; a = t_a; b = t_b; #1;
            tests = tests + 1;
            if (c !== expected || zero !== (expected == 0)) begin
                errors = errors + 1;
                $display("  [FAIL] %0s a=%h b=%h -> got %h, expected %h (zero=%b)",
                         name, t_a, t_b, c, expected, zero);
            end
        end
    endtask

    integer k;
    reg [3:0] rop;
    initial begin
        $dumpfile("alu_tb.vcd");
        $dumpvars(0, alu_tb);
        $display("=== ALU testbench ===");

        // ---------------- directed --------------------------------------
        check(`OP_ALU_ADD , 32'd15,        32'd25,        32'd40,        "ADD");
        check(`OP_ALU_ADD , 32'h7FFF_FFFF, 32'd1,         32'h8000_0000, "ADD ovf");
        check(`OP_ALU_ADD , 32'hFFFF_FFFF, 32'd1,         32'd0,         "ADD wrap");
        check(`OP_ALU_SUB , 32'd50,        32'd50,        32'd0,         "SUB zero");
        check(`OP_ALU_SUB , 32'd0,         32'd1,         32'hFFFF_FFFF, "SUB neg");
        check(`OP_ALU_AND , 32'hF0F0_FFFF, 32'hFF00_FFFF, 32'hF000_FFFF, "AND");
        check(`OP_ALU_OR  , 32'hF0F0_0000, 32'h0F0F_0000, 32'hFFFF_0000, "OR");
        check(`OP_ALU_XOR , 32'hAAAA_5555, 32'hFFFF_FFFF, 32'h5555_AAAA, "XOR");
        check(`OP_ALU_SLT , -32'd5,        32'd10,        32'd1,         "SLT");
        check(`OP_ALU_SLT , 32'd10,        -32'd5,        32'd0,         "SLT 2");
        // The test that separates SLT from SLTU: 0xFFFFFFFF is -1 signed,
        // but the largest number unsigned.
        check(`OP_ALU_SLT , 32'hFFFF_FFFF, 32'd1,         32'd1,         "SLT -1");
        check(`OP_ALU_SLTU, 32'hFFFF_FFFF, 32'd1,         32'd0,         "SLTU -1");
        check(`OP_ALU_SLTU, 32'd1,         32'hFFFF_FFFF, 32'd1,         "SLTU");
        check(`OP_ALU_SLL , 32'd1,         32'd31,        32'h8000_0000, "SLL 31");
        check(`OP_ALU_SLL , 32'h1234_5678, 32'd0,         32'h1234_5678, "SLL 0");
        check(`OP_ALU_SLL , 32'd1,         32'd36,        32'd16,        "SLL 36"); // only b[4:0]=4
        check(`OP_ALU_SRL , 32'h8000_0000, 32'd4,         32'h0800_0000, "SRL");
        check(`OP_ALU_SRL , 32'h8000_0000, 32'd31,        32'd1,         "SRL 31");
        check(`OP_ALU_SRA , 32'h8000_0000, 32'd4,         32'hF800_0000, "SRA");
        check(`OP_ALU_SRA , 32'h8000_0000, 32'd31,        32'hFFFF_FFFF, "SRA 31");
        check(`OP_ALU_SRA , 32'h4000_0000, 32'd4,         32'h0400_0000, "SRA pos");
        check(4'b1111     , 32'd5,         32'd6,         32'd0,         "illegal");

        // ---------------- random vs reference ---------------------------
        for (k = 0; k < 2000; k = k + 1) begin
            rop = $urandom % 10;
            a   = $urandom;
            b   = $urandom;
            check(rop, a, b, ref_alu(rop, a, b), "RANDOM");
        end

        if (errors == 0) $display("ALU: ALL %0d TESTS PASSED", tests);
        else             $display("ALU: %0d / %0d TESTS FAILED", errors, tests);
        $finish;
    end

endmodule
