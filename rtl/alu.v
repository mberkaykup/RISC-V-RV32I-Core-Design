`timescale 1ns / 1ps
// =============================================================================
// alu.v - 32-bit RV32I ALU
// Combinational. Shifts use only i_b[4:0], as the RISC-V spec requires.
// o_zero is kept for debugging/branch use (branches use branch_unit.v).
// =============================================================================
`include "riscv_defines.vh"

module alu (
    input  wire [3:0]             i_alu_op,
    input  wire [`DATA_WIDTH-1:0] i_a,
    input  wire [`DATA_WIDTH-1:0] i_b,

    output reg  [`DATA_WIDTH-1:0] o_c,
    output wire                   o_zero
);

    assign o_zero = (o_c == {`DATA_WIDTH{1'b0}});

    always @(*) begin
        case (i_alu_op)
            `OP_ALU_ADD  : o_c = i_a + i_b;
            `OP_ALU_SUB  : o_c = i_a - i_b;
            `OP_ALU_AND  : o_c = i_a & i_b;
            `OP_ALU_OR   : o_c = i_a | i_b;
            `OP_ALU_XOR  : o_c = i_a ^ i_b;
            `OP_ALU_SLT  : o_c = ($signed(i_a) < $signed(i_b)) ? 32'd1 : 32'd0;
            `OP_ALU_SLTU : o_c = (i_a < i_b) ? 32'd1 : 32'd0;
            `OP_ALU_SLL  : o_c = i_a << i_b[4:0];
            `OP_ALU_SRL  : o_c = i_a >> i_b[4:0];
            `OP_ALU_SRA  : o_c = $signed(i_a) >>> i_b[4:0];
            default      : o_c = {`DATA_WIDTH{1'b0}};
        endcase
    end

endmodule
