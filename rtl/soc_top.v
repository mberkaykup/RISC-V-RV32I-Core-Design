`timescale 1ns / 1ps
// =============================================================================
// soc_top.v - Core + memories + memory-mapped peripherals
// Used both by the simulation testbench and by the FPGA top level.
//
// Memory map
//   0x0000_0000 - 0x0000_3FFF  IMEM  16 KiB  (code)
//   0x0001_0000 - 0x0001_3FFF  DMEM  16 KiB  (data, stack)
//   0x8000_0000                LED register        (R/W)
//   0x8000_0004                UART TX             (W: byte, R: bit0 = busy)
//   0x8000_0008                cycle counter       (R)
//   0x8000_000C                TOHOST              (W: 1 = PASS, else FAIL)
// =============================================================================
`include "riscv_defines.vh"

module soc_top #(
    parameter IMEM_INIT    = "imem.mem",
    parameter DMEM_INIT    = "dmem.mem",
    parameter CLKS_PER_BIT = 217
) (
    input  wire        i_clk,
    input  wire        i_rst,
    output reg  [15:0] o_led,
    output wire        o_uart_tx,

    // observation ports (used by the testbench)
    output wire        o_uart_wr,
    output wire [7:0]  o_uart_byte,
    output reg         o_tohost_valid,
    output reg  [31:0] o_tohost_data,
    output wire [31:0] o_pc
);

    // ------------------------------------------------------------- core ----
    wire [31:0] imem_addr, imem_rdata;
    wire [31:0] d_addr, d_wdata, d_rdata;
    wire [3:0]  d_be;
    wire        d_we, d_re;

    riscv_core u_core (
        .i_clk(i_clk), .i_rst(i_rst),
        .o_imem_addr(imem_addr), .i_imem_rdata(imem_rdata),
        .o_dmem_addr(d_addr), .o_dmem_wdata(d_wdata), .o_dmem_be(d_be),
        .o_dmem_we(d_we), .o_dmem_re(d_re), .i_dmem_rdata(d_rdata),
        .o_pc(o_pc)
    );

    // ------------------------------------------------------------- IMEM ----
    imem #(.INIT_FILE(IMEM_INIT)) u_imem (
        .i_clk(i_clk), .i_addr(imem_addr), .o_rdata(imem_rdata));

    // ---------------------------------------------------- address decode ----
    wire sel_dmem = (d_addr[31:16] == 16'h0001);
    wire sel_mmio =  d_addr[31];

    // ------------------------------------------------------------- DMEM ----
    wire [31:0] dmem_rdata;
    dmem #(.INIT_FILE(DMEM_INIT)) u_dmem (
        .i_clk  (i_clk),
        .i_en   (sel_dmem & (d_re | d_we)),
        .i_we   ((sel_dmem & d_we) ? d_be : 4'b0000),
        .i_addr (d_addr),
        .i_wdata(d_wdata),
        .o_rdata(dmem_rdata)
    );

    // ------------------------------------------------------------- MMIO ----
    reg  [31:0] cycle_cnt;
    wire        uart_busy;

    always @(posedge i_clk) begin
        if (i_rst) cycle_cnt <= 32'd0;
        else       cycle_cnt <= cycle_cnt + 1'b1;
    end

    wire mmio_wr = sel_mmio & d_we;
    assign o_uart_wr   = mmio_wr && (d_addr == `MMIO_UART) && !uart_busy;
    assign o_uart_byte = d_wdata[7:0];

    always @(posedge i_clk) begin
        if (i_rst) begin
            o_led <= 16'd0; o_tohost_valid <= 1'b0; o_tohost_data <= 32'd0;
        end else begin
            o_tohost_valid <= 1'b0;
            if (mmio_wr && d_addr == `MMIO_LED)    o_led <= d_wdata[15:0];
            if (mmio_wr && d_addr == `MMIO_TOHOST) begin
                o_tohost_valid <= 1'b1;
                o_tohost_data  <= d_wdata;
            end
        end
    end

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_uart (
        .i_clk(i_clk), .i_rst(i_rst), .i_valid(o_uart_wr),
        .i_data(o_uart_byte), .o_tx(o_uart_tx), .o_busy(uart_busy));

    // MMIO read data is registered on the negedge, like DMEM, so both paths
    // have the same timing.
    reg [31:0] mmio_rdata_q;
    reg        mmio_sel_q;
    always @(negedge i_clk) begin
        mmio_sel_q <= sel_mmio;
        case (d_addr)
            `MMIO_LED   : mmio_rdata_q <= {16'd0, o_led};
            `MMIO_UART  : mmio_rdata_q <= {31'd0, uart_busy};
            `MMIO_CYCLE : mmio_rdata_q <= cycle_cnt;
            default     : mmio_rdata_q <= 32'd0;
        endcase
    end

    assign d_rdata = mmio_sel_q ? mmio_rdata_q : dmem_rdata;

endmodule
