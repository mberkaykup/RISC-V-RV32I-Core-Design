`timescale 1ns / 1ps
// =============================================================================
// dmem.v - Data memory (inferred Block RAM with byte-write enables)
// Clocked on the NEGATIVE edge so a single-cycle core can load data in the
// same cycle (address in first half-cycle, data back before the next posedge).
// Written in Xilinx's recommended byte-write-enable template so Vivado maps it
// onto RAMB36 primitives.
// =============================================================================
module dmem #(
    parameter DEPTH_WORDS = 4096,                 // 16 KiB
    parameter INIT_FILE   = "dmem.mem"
) (
    input  wire        i_clk,
    input  wire        i_en,
    input  wire [3:0]  i_we,          // byte write enables
    input  wire [31:0] i_addr,        // byte address
    input  wire [31:0] i_wdata,
    output reg  [31:0] o_rdata
);

    localparam AW = $clog2(DEPTH_WORDS);
    wire [AW-1:0] waddr = i_addr[AW+1:2];

    (* ram_style = "block" *)
    reg [31:0] mem [0:DEPTH_WORDS-1];

    integer i;
    initial begin
        for (i = 0; i < DEPTH_WORDS; i = i + 1) mem[i] = 32'd0;
        if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
    end

    always @(negedge i_clk) begin
        if (i_en) begin
            if (i_we[0]) mem[waddr][ 7: 0] <= i_wdata[ 7: 0];
            if (i_we[1]) mem[waddr][15: 8] <= i_wdata[15: 8];
            if (i_we[2]) mem[waddr][23:16] <= i_wdata[23:16];
            if (i_we[3]) mem[waddr][31:24] <= i_wdata[31:24];
            o_rdata <= mem[waddr];
        end
    end

endmodule
