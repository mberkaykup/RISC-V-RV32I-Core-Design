`timescale 1ns / 1ps
// =============================================================================
// alu_control.v - Picks the ALU operation from funct3 / funct7[5]
//
//  funct3 | R-type (OP)              | I-type (OP-IMM)
//  -------+--------------------------+-------------------------
//   000   | ADD (f7=0) / SUB (f7=1)  | ADDI  (no SUBI exists)
//   001   | SLL                      | SLLI
//   010   | SLT                      | SLTI
//   011   | SLTU                     | SLTIU
//   100   | XOR                      | XORI
//   101   | SRL (f7=0) / SRA (f7=1)  | SRLI / SRAI (same bit)
//   110   | OR                       | ORI
//   111   | AND                      | ANDI
//
// For ADDI, instr[30] is part of the immediate, so it must NOT select SUB.
// =============================================================================
`include "riscv_defines.vh"

module alu_control (
    input  wire [1:0] i_alu_cls,
    input  wire [2:0] i_funct3,
    input  wire       i_funct7_5,    // instr[30]
    output reg  [3:0] o_alu_op
);

    always @(*) begin
        if (i_alu_cls == `ALUCLS_ADD) begin
            o_alu_op = `OP_ALU_ADD;
        end else begin
            case (i_funct3)
                3'b000: o_alu_op = (i_alu_cls == `ALUCLS_OP && i_funct7_5)
                                   ? `OP_ALU_SUB : `OP_ALU_ADD;
                3'b001: o_alu_op = `OP_ALU_SLL;
                3'b010: o_alu_op = `OP_ALU_SLT;
                3'b011: o_alu_op = `OP_ALU_SLTU;
                3'b100: o_alu_op = `OP_ALU_XOR;
                3'b101: o_alu_op = i_funct7_5 ? `OP_ALU_SRA : `OP_ALU_SRL;
                3'b110: o_alu_op = `OP_ALU_OR;
                default:o_alu_op = `OP_ALU_AND;    // 3'b111
            endcase
        end
    end

endmodule
