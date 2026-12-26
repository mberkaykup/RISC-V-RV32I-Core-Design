`timescale 1ns / 1ps
// =============================================================================
// imm_gen.v - Immediate generator
// Rebuilds the 32-bit sign-extended immediate from the bits scattered in the
// instruction word. RISC-V keeps the sign bit at instr[31] in every format, so
// sign extension is always {N{instr[31]}}.
//
//   I : imm[11:0]                    = instr[31:20]
//   S : imm[11:5] | imm[4:0]         = instr[31:25] | instr[11:7]
//   B : imm[12|10:5] | imm[4:1|11]   (bit 0 always 0)
//   U : imm[31:12]                   (low 12 bits 0)
//   J : imm[20|10:1|11|19:12]        (bit 0 always 0)
// =============================================================================
`include "riscv_defines.vh"

module imm_gen (
    input  wire [31:0] i_instr,
    input  wire [2:0]  i_imm_type,
    output reg  [31:0] o_imm
);

    always @(*) begin
        case (i_imm_type)
            `IMM_I : o_imm = {{20{i_instr[31]}}, i_instr[31:20]};
            `IMM_S : o_imm = {{20{i_instr[31]}}, i_instr[31:25], i_instr[11:7]};
            `IMM_B : o_imm = {{19{i_instr[31]}}, i_instr[31], i_instr[7],
                              i_instr[30:25], i_instr[11:8], 1'b0};
            `IMM_U : o_imm = {i_instr[31:12], 12'b0};
            `IMM_J : o_imm = {{11{i_instr[31]}}, i_instr[31], i_instr[19:12],
                              i_instr[20], i_instr[30:21], 1'b0};
            default: o_imm = 32'd0;
        endcase
    end

endmodule
