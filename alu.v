`timescale 1ns / 1ps


`define DATA_WIDTH 32


`define OP_ALU_ADD    4'b0000 // Add
`define OP_ALU_SUB    4'b0001 // Subtract
`define OP_ALU_AND    4'b0010 // Bitwise AND
`define OP_ALU_OR     4'b0011 // Bitwise OR
`define OP_ALU_XOR    4'b0100 // Bitwise XOR
`define OP_ALU_SLT    4'b0101 // Set Less Than (signed)
`define OP_ALU_SLTU   4'b0110 // Set Less Than (unsigned)
`define OP_ALU_SLL    4'b0111 // Shift Left Logical
`define OP_ALU_SRL    4'b1000 // Shift Right Logical
`define OP_ALU_SRA    4'b1001 // Shift Right Arithmetic

module alu (
    
    input  wire [3:0] i_alu_op,
    input  wire [`DATA_WIDTH-1:0] i_a,
    input  wire [`DATA_WIDTH-1:0] i_b,
    
    
    output reg [`DATA_WIDTH-1:0] o_c,
    output wire o_zero
);

    
    assign o_zero = (o_c == {`DATA_WIDTH{1'b0}});

    always @(*) begin
        case (i_alu_op)
        
        `OP_ALU_ADD : o_c = i_a + i_b;
        `OP_ALU_SUB : o_c = i_a - i_b;
        `OP_ALU_AND : o_c = i_a & i_b;
        `OP_ALU_OR : o_c = i_a | i_b;
        `OP_ALU_XOR : o_c = i_a ^ i_b;
        `OP_ALU_SLT : o_c = ($signed(i_a) < $signed(i_b)) ? 32'd1 : 32'd0;
        `OP_ALU_SLTU : o_c = (i_a < i_b) ? 32'd1 : 32'd0;
        `OP_ALU_SLL : o_c = i_a << i_b[4:0];
        `OP_ALU_SRL : o_c = i_a >> i_b[4:0];
        `OP_ALU_SRA : o_c = $signed(i_a) >>> i_b[4:0];
        default : o_c = {`DATA_WIDTH{1'b0}};
        
        endcase
        end

endmodule
