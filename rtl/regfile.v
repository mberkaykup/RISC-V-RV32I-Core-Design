`timescale 1ns / 1ps
// =============================================================================
// regfile.v - 32 x 32-bit register file
//  * 2 asynchronous (combinational) read ports  -> rs1, rs2
//  * 1 synchronous write port (posedge clk)     -> rd
//  * x0 is hard-wired to zero: writes to it are ignored, reads return 0.
// Asynchronous reads let a single-cycle core read operands in the same cycle
// the instruction arrives. Vivado maps this to distributed (LUT) RAM.
// =============================================================================
module regfile (
    input  wire        i_clk,
    input  wire        i_we,          // write enable
    input  wire [4:0]  i_rs1_addr,
    input  wire [4:0]  i_rs2_addr,
    input  wire [4:0]  i_rd_addr,
    input  wire [31:0] i_rd_data,

    output wire [31:0] o_rs1_data,
    output wire [31:0] o_rs2_data
);

    reg [31:0] regs [1:31];   // x1..x31; x0 has no storage

    integer i;
    initial begin
        for (i = 1; i < 32; i = i + 1) regs[i] = 32'd0;
    end

    always @(posedge i_clk) begin
        if (i_we && (i_rd_addr != 5'd0))
            regs[i_rd_addr] <= i_rd_data;
    end

    assign o_rs1_data = (i_rs1_addr == 5'd0) ? 32'd0 : regs[i_rs1_addr];
    assign o_rs2_data = (i_rs2_addr == 5'd0) ? 32'd0 : regs[i_rs2_addr];

endmodule
