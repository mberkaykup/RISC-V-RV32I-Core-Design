`timescale 1ns / 1ps
// =============================================================================
// control_unit.v - Main decoder
// Looks only at the 7-bit opcode and produces the datapath control signals.
// The exact ALU operation is decided later by alu_control.v (funct3/funct7).
//
//  opcode   | reg_we a_sel b_imm mem_rd mem_wr wb_sel  imm  branch jal jalr
//  ---------+-------------------------------------------------------------
//  LUI      |   1    ZERO   1     0      0     ALU    U     0     0   0
//  AUIPC    |   1    PC     1     0      0     ALU    U     0     0   0
//  JAL      |   1    -      -     0      0     PC+4   J     0     1   0
//  JALR     |   1    RS1    1     0      0     PC+4   I     0     0   1
//  BRANCH   |   0    -      -     0      0     -      B     1     0   0
//  LOAD     |   1    RS1    1     1      0     MEM    I     0     0   0
//  STORE    |   0    RS1    1     0      1     -      S     0     0   0
//  OP-IMM   |   1    RS1    1     0      0     ALU    I     0     0   0
//  OP       |   1    RS1    0     0      0     ALU    -     0     0   0
//  CUSTOM-0 |   1    -      -     0      0     ACCEL  -     0     0   0
//  FENCE/SYSTEM/illegal -> NOP (nothing written)
// =============================================================================
`include "riscv_defines.vh"

module control_unit (
    input  wire [6:0] i_opcode,

    output reg        o_reg_we,      // write rd
    output reg  [1:0] o_a_sel,       // ALU operand A: rs1 / pc / zero
    output reg        o_b_imm,       // ALU operand B: 0 = rs2, 1 = immediate
    output reg        o_mem_rd,      // load
    output reg        o_mem_wr,      // store
    output reg  [1:0] o_wb_sel,      // write-back source
    output reg  [2:0] o_imm_type,
    output reg  [1:0] o_alu_cls,     // class passed to alu_control
    output reg        o_branch,
    output reg        o_jal,
    output reg        o_jalr
);

    always @(*) begin
        // safe defaults = NOP
        o_reg_we   = 1'b0;
        o_a_sel    = `ASEL_RS1;
        o_b_imm    = 1'b0;
        o_mem_rd   = 1'b0;
        o_mem_wr   = 1'b0;
        o_wb_sel   = `WB_ALU;
        o_imm_type = `IMM_I;
        o_alu_cls  = `ALUCLS_ADD;
        o_branch   = 1'b0;
        o_jal      = 1'b0;
        o_jalr     = 1'b0;

        case (i_opcode)
            `OPC_LUI: begin
                o_reg_we = 1'b1; o_a_sel = `ASEL_ZERO; o_b_imm = 1'b1;
                o_imm_type = `IMM_U;
            end
            `OPC_AUIPC: begin
                o_reg_we = 1'b1; o_a_sel = `ASEL_PC; o_b_imm = 1'b1;
                o_imm_type = `IMM_U;
            end
            `OPC_JAL: begin
                o_reg_we = 1'b1; o_wb_sel = `WB_PC4; o_imm_type = `IMM_J;
                o_jal = 1'b1;
            end
            `OPC_JALR: begin
                o_reg_we = 1'b1; o_b_imm = 1'b1; o_wb_sel = `WB_PC4;
                o_imm_type = `IMM_I; o_jalr = 1'b1;
            end
            `OPC_BRANCH: begin
                o_imm_type = `IMM_B; o_branch = 1'b1;
            end
            `OPC_LOAD: begin
                o_reg_we = 1'b1; o_b_imm = 1'b1; o_mem_rd = 1'b1;
                o_wb_sel = `WB_MEM; o_imm_type = `IMM_I;
            end
            `OPC_STORE: begin
                o_b_imm = 1'b1; o_mem_wr = 1'b1; o_imm_type = `IMM_S;
            end
            `OPC_OP_IMM: begin
                o_reg_we = 1'b1; o_b_imm = 1'b1; o_imm_type = `IMM_I;
                o_alu_cls = `ALUCLS_IMM;
            end
            `OPC_OP: begin
                o_reg_we = 1'b1; o_alu_cls = `ALUCLS_OP;
            end
            `OPC_CUSTOM0: begin
                o_reg_we = 1'b1; o_wb_sel = `WB_ACCEL;
            end
            default: ; // FENCE, ECALL, EBREAK, illegal -> NOP
        endcase
    end

endmodule
