`timescale 1ns / 1ps
// =============================================================================
// imm_gen_tb.v - Immediate generator testbench
// Uses real instruction encodings (produced by the RISC-V GNU assembler) and
// checks the decoded immediate for every format, positive and negative.
// =============================================================================
`include "riscv_defines.vh"

module imm_gen_tb;

    reg  [31:0] instr;
    reg  [2:0]  t;
    wire [31:0] imm;
    integer errors = 0, tests = 0;

    imm_gen uut (.i_instr(instr), .i_imm_type(t), .o_imm(imm));

    task check(input [31:0] i, input [2:0] ty, input [31:0] exp, input [8*24-1:0] name);
        begin
            instr = i; t = ty; #1;
            tests = tests + 1;
            if (imm !== exp) begin
                errors = errors + 1;
                $display("  [FAIL] %0s: instr=%h got %h expected %h", name, i, imm, exp);
            end
        end
    endtask

    initial begin
        $display("=== Immediate generator testbench ===");
        // I-type
        check(32'h7ff00093, `IMM_I, 32'd2047,      "addi x1,x0,2047");
        check(32'h80000093, `IMM_I, -32'd2048,     "addi x1,x0,-2048");
        check(32'hfff00093, `IMM_I, -32'd1,        "addi x1,x0,-1");
        // S-type
        check(32'h7e112fa3, `IMM_S, 32'd2047,      "sw x1,2047(x2)");
        check(32'h80112023, `IMM_S, -32'd2048,     "sw x1,-2048(x2)");
        check(32'hfe112e23, `IMM_S, -32'd4,        "sw x1,-4(x2)");
        // B-type
        check(32'h00208463, `IMM_B, 32'd8,         "beq x1,x2,+8");
        check(32'hfe208ee3, `IMM_B, -32'd4,        "beq x1,x2,-4");
        check(32'h7e208fe3, `IMM_B, 32'd4094,      "beq x1,x2,+4094");
        check(32'h80208063, `IMM_B, -32'd4096,     "beq x1,x2,-4096");
        // U-type
        check(32'h123450b7, `IMM_U, 32'h1234_5000, "lui x1,0x12345");
        check(32'hfffff0b7, `IMM_U, 32'hFFFF_F000, "lui x1,0xfffff");
        // J-type
        check(32'h008000ef, `IMM_J, 32'd8,         "jal x1,+8");
        check(32'hffdff0ef, `IMM_J, -32'd4,        "jal x1,-4");
        check(32'h7ffff0ef, `IMM_J, 32'd1048574,   "jal x1,+1048574");
        check(32'h800000ef, `IMM_J, -32'd1048576,  "jal x1,-1048576");

        if (errors == 0) $display("IMM_GEN: ALL %0d TESTS PASSED", tests);
        else             $display("IMM_GEN: %0d / %0d TESTS FAILED", errors, tests);
        $finish;
    end

endmodule
