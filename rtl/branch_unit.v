`timescale 1ns / 1ps
// =============================================================================
// branch_unit.v - Branch condition evaluation
// A dedicated comparator (instead of reusing the ALU) keeps the ALU free to
// compute nothing else and makes the decision logic easy to read.
//   000 BEQ  001 BNE  100 BLT  101 BGE  110 BLTU  111 BGEU
// =============================================================================
module branch_unit (
    input  wire [2:0]  i_funct3,
    input  wire [31:0] i_rs1,
    input  wire [31:0] i_rs2,
    output reg         o_taken
);

    wire eq  = (i_rs1 == i_rs2);
    wire lt  = ($signed(i_rs1) < $signed(i_rs2));
    wire ltu = (i_rs1 < i_rs2);

    always @(*) begin
        case (i_funct3)
            3'b000:  o_taken =  eq;   // BEQ
            3'b001:  o_taken = ~eq;   // BNE
            3'b100:  o_taken =  lt;   // BLT
            3'b101:  o_taken = ~lt;   // BGE
            3'b110:  o_taken =  ltu;  // BLTU
            3'b111:  o_taken = ~ltu;  // BGEU
            default: o_taken = 1'b0;
        endcase
    end

endmodule
