`timescale 1ns / 1ps
// =============================================================================
// accel_unit.v - Phase 4: custom hardware accelerator
// Executes R-type instructions on the RISC-V "custom-0" opcode (0001011),
// which the spec reserves for vendor extensions. Single-cycle, combinational.
//
//  funct3 | mnemonic | operation
//  -------+----------+---------------------------------------------------------
//   000   | CMUL     | rd = (rs1 * rs2)[31:0]   (RV32I has no multiply!)
//   001   | CDOT4    | rd = sum_{k=0..3} int8(rs1.b[k]) * int8(rs2.b[k])
//         |          |   -> 4-lane signed 8-bit dot product (int8 ML kernels)
//   010   | CSAD4    | rd = sum_{k=0..3} |uint8(rs1.b[k]) - uint8(rs2.b[k])|
//         |          |   -> sum of absolute differences (image/video kernels)
//
// From C:  asm(".insn r 0x0B, 1, 0, %0, %1, %2" : "=r"(rd) : "r"(a), "r"(b));
// On a 7-series FPGA the 32x32 multiplier maps to DSP48E1 slices.
// =============================================================================
module accel_unit (
    input  wire [2:0]  i_funct3,
    input  wire [31:0] i_rs1,
    input  wire [31:0] i_rs2,
    output reg  [31:0] o_result
);

    // ---- CMUL ----
    wire [31:0] mul_lo = i_rs1 * i_rs2;

    // ---- CDOT4: four signed 8x8 products ----
    wire signed [15:0] p0 = $signed(i_rs1[ 7: 0]) * $signed(i_rs2[ 7: 0]);
    wire signed [15:0] p1 = $signed(i_rs1[15: 8]) * $signed(i_rs2[15: 8]);
    wire signed [15:0] p2 = $signed(i_rs1[23:16]) * $signed(i_rs2[23:16]);
    wire signed [15:0] p3 = $signed(i_rs1[31:24]) * $signed(i_rs2[31:24]);
    wire signed [31:0] dot = {{16{p0[15]}}, p0} + {{16{p1[15]}}, p1}
                           + {{16{p2[15]}}, p2} + {{16{p3[15]}}, p3};

    // ---- CSAD4: four unsigned absolute differences ----
    function [7:0] absdiff(input [7:0] x, input [7:0] y);
        absdiff = (x > y) ? (x - y) : (y - x);
    endfunction
    wire [9:0] sad = {2'b00, absdiff(i_rs1[ 7: 0], i_rs2[ 7: 0])}
                   + {2'b00, absdiff(i_rs1[15: 8], i_rs2[15: 8])}
                   + {2'b00, absdiff(i_rs1[23:16], i_rs2[23:16])}
                   + {2'b00, absdiff(i_rs1[31:24], i_rs2[31:24])};

    always @(*) begin
        case (i_funct3)
            3'b000:  o_result = mul_lo;
            3'b001:  o_result = dot;
            3'b010:  o_result = {22'd0, sad};
            default: o_result = 32'd0;
        endcase
    end

endmodule
