`timescale 1ns / 1ps
// =============================================================================
// imem.v - Instruction memory (synchronous ROM -> inferred Block RAM)
// Word addressed; i_addr is a byte address. Loaded from a hex file with one
// 32-bit word per line (produced by tools/bin2mem.py from the compiled ELF).
// =============================================================================
module imem #(
    parameter DEPTH_WORDS = 4096,                 // 16 KiB
    parameter INIT_FILE   = "imem.mem"
) (
    input  wire        i_clk,
    input  wire [31:0] i_addr,
    output reg  [31:0] o_rdata
);

    localparam AW = $clog2(DEPTH_WORDS);

    (* ram_style = "block" *)
    reg [31:0] mem [0:DEPTH_WORDS-1];

    integer i;
    initial begin
        for (i = 0; i < DEPTH_WORDS; i = i + 1) mem[i] = 32'h0000_0013; // NOP
        if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
    end

    always @(posedge i_clk)
        o_rdata <= mem[i_addr[AW+1:2]];

endmodule
