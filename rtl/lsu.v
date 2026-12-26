`timescale 1ns / 1ps
// =============================================================================
// lsu.v - Load/Store unit (byte lane alignment)
// Memory is 32 bits wide and word addressed. Sub-word accesses are handled by
// byte enables (stores) and by selecting + extending a lane (loads).
//
//  Stores (funct3): 000 SB, 001 SH, 010 SW
//    byte k of the word is written when o_be[k] = 1; the data is replicated
//    so the right lane always carries the value.
//  Loads  (funct3): 000 LB, 001 LH, 010 LW, 100 LBU, 101 LHU
//    pick the lane with addr[1:0], then sign- or zero-extend.
// Misaligned accesses are not supported (as allowed for simple RV32I cores).
// =============================================================================
module lsu (
    input  wire [2:0]  i_funct3,
    input  wire [1:0]  i_addr_lo,     // address bits [1:0]
    input  wire        i_mem_wr,
    input  wire [31:0] i_store_data,  // rs2
    input  wire [31:0] i_mem_rdata,   // full word read from memory

    output reg  [3:0]  o_be,          // byte write enables
    output reg  [31:0] o_wdata,       // aligned store data
    output reg  [31:0] o_load_data    // extended load result
);

    // ---------------- store path ----------------
    always @(*) begin
        o_be    = 4'b0000;
        o_wdata = i_store_data;
        if (i_mem_wr) begin
            case (i_funct3[1:0])
                2'b00: begin                       // SB
                    o_wdata = {4{i_store_data[7:0]}};
                    o_be    = 4'b0001 << i_addr_lo;
                end
                2'b01: begin                       // SH
                    o_wdata = {2{i_store_data[15:0]}};
                    o_be    = i_addr_lo[1] ? 4'b1100 : 4'b0011;
                end
                default: begin                     // SW
                    o_wdata = i_store_data;
                    o_be    = 4'b1111;
                end
            endcase
        end
    end

    // ---------------- load path -----------------
    reg [7:0]  byte_sel;
    reg [15:0] half_sel;

    always @(*) begin
        case (i_addr_lo)
            2'd0: byte_sel = i_mem_rdata[7:0];
            2'd1: byte_sel = i_mem_rdata[15:8];
            2'd2: byte_sel = i_mem_rdata[23:16];
            default: byte_sel = i_mem_rdata[31:24];
        endcase
        half_sel = i_addr_lo[1] ? i_mem_rdata[31:16] : i_mem_rdata[15:0];

        case (i_funct3)
            3'b000:  o_load_data = {{24{byte_sel[7]}},  byte_sel};   // LB
            3'b001:  o_load_data = {{16{half_sel[15]}}, half_sel};   // LH
            3'b100:  o_load_data = {24'd0, byte_sel};                // LBU
            3'b101:  o_load_data = {16'd0, half_sel};                // LHU
            default: o_load_data = i_mem_rdata;                      // LW
        endcase
    end

endmodule
