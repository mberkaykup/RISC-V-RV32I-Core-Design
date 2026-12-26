`timescale 1ns / 1ps
// =============================================================================
// riscv_core.v - Single-cycle RV32I core (+ custom-0 accelerator instructions)
//
// Every instruction completes in one clock cycle:
//
//   PC --> IMEM --> instr --> decode / regfile read / imm_gen
//                                 |
//                     ALU / branch_unit / accel_unit
//                                 |
//                     DMEM (loads/stores) via LSU
//                                 |
//                     write-back mux --> regfile (posedge)
//
// Memory timing (so that FPGA block RAMs can be used, see Phase 3):
//  * IMEM is a synchronous BRAM addressed with pc_next. At the clock edge where
//    PC <= pc_next, the BRAM also latches mem[pc_next], so during the cycle the
//    BRAM output is exactly the instruction at PC.
//  * DMEM is a synchronous BRAM clocked on the NEGATIVE edge. The address is
//    ready in the first half of the cycle, read data arrives at the negedge and
//    is written back to the register file at the next posedge.
//
// Unsupported: FENCE/ECALL/EBREAK execute as NOPs, no CSRs, no interrupts.
// =============================================================================
`include "riscv_defines.vh"

module riscv_core (
    input  wire        i_clk,
    input  wire        i_rst,          // synchronous, active high

    // instruction memory
    output wire [31:0] o_imem_addr,    // = pc_next (byte address)
    input  wire [31:0] i_imem_rdata,   // instruction at PC

    // data memory / MMIO
    output wire [31:0] o_dmem_addr,
    output wire [31:0] o_dmem_wdata,
    output wire [3:0]  o_dmem_be,      // byte enables (stores)
    output wire        o_dmem_we,
    output wire        o_dmem_re,
    input  wire [31:0] i_dmem_rdata,

    // debug
    output wire [31:0] o_pc
);

    // ------------------------------------------------------------------ PC --
    reg  [31:0] pc;
    wire [31:0] pc_next;
    wire [31:0] pc_plus4 = pc + 32'd4;

    always @(posedge i_clk) begin
        if (i_rst) pc <= 32'd0;
        else       pc <= pc_next;
    end

    assign o_pc        = pc;
    assign o_imem_addr = i_rst ? 32'd0 : pc_next;

    // -------------------------------------------------------------- decode --
    wire [31:0] instr  = i_imem_rdata;
    wire [6:0]  opcode = instr[6:0];
    wire [4:0]  rd     = instr[11:7];
    wire [2:0]  funct3 = instr[14:12];
    wire [4:0]  rs1    = instr[19:15];
    wire [4:0]  rs2    = instr[24:20];
    wire        f7_5   = instr[30];

    wire       reg_we, b_imm, mem_rd, mem_wr, is_branch, is_jal, is_jalr;
    wire [1:0] a_sel, wb_sel, alu_cls;
    wire [2:0] imm_type;

    control_unit u_ctrl (
        .i_opcode  (opcode),
        .o_reg_we  (reg_we),   .o_a_sel   (a_sel),    .o_b_imm  (b_imm),
        .o_mem_rd  (mem_rd),   .o_mem_wr  (mem_wr),   .o_wb_sel (wb_sel),
        .o_imm_type(imm_type), .o_alu_cls (alu_cls),
        .o_branch  (is_branch),.o_jal     (is_jal),   .o_jalr   (is_jalr)
    );

    // ------------------------------------------------------- register file --
    wire [31:0] rs1_data, rs2_data, wb_data;

    regfile u_rf (
        .i_clk     (i_clk),
        .i_we      (reg_we & ~i_rst),
        .i_rs1_addr(rs1),      .i_rs2_addr(rs2),
        .i_rd_addr (rd),       .i_rd_data (wb_data),
        .o_rs1_data(rs1_data), .o_rs2_data(rs2_data)
    );

    // ----------------------------------------------------------- immediate --
    wire [31:0] imm;
    imm_gen u_imm (.i_instr(instr), .i_imm_type(imm_type), .o_imm(imm));

    // ----------------------------------------------------------------- ALU --
    wire [3:0]  alu_op;
    wire [31:0] alu_a, alu_b, alu_y;
    wire        alu_zero;

    alu_control u_aluctl (.i_alu_cls(alu_cls), .i_funct3(funct3),
                          .i_funct7_5(f7_5), .o_alu_op(alu_op));

    assign alu_a = (a_sel == `ASEL_PC)   ? pc    :
                   (a_sel == `ASEL_ZERO) ? 32'd0 : rs1_data;
    assign alu_b = b_imm ? imm : rs2_data;

    alu u_alu (.i_alu_op(alu_op), .i_a(alu_a), .i_b(alu_b),
               .o_c(alu_y), .o_zero(alu_zero));

    // ------------------------------------------------------------- branches --
    wire br_taken;
    branch_unit u_br (.i_funct3(funct3), .i_rs1(rs1_data), .i_rs2(rs2_data),
                      .o_taken(br_taken));

    wire [31:0] pc_target = pc + imm;                     // JAL / branches

    assign pc_next = is_jal                  ? pc_target :
                     is_jalr                 ? {alu_y[31:1], 1'b0} :
                     (is_branch && br_taken) ? pc_target :
                                               pc_plus4;

    // ------------------------------------------------------- load / store --
    wire [31:0] load_data;
    lsu u_lsu (
        .i_funct3    (funct3),       .i_addr_lo  (alu_y[1:0]),
        .i_mem_wr    (mem_wr),       .i_store_data(rs2_data),
        .i_mem_rdata (i_dmem_rdata),
        .o_be        (o_dmem_be),    .o_wdata    (o_dmem_wdata),
        .o_load_data (load_data)
    );

    assign o_dmem_addr = alu_y;
    assign o_dmem_we   = mem_wr & ~i_rst;
    assign o_dmem_re   = mem_rd & ~i_rst;

    // --------------------------------------------- Phase 4 accelerator -----
    wire [31:0] accel_y;
    accel_unit u_accel (.i_funct3(funct3), .i_rs1(rs1_data), .i_rs2(rs2_data),
                        .o_result(accel_y));

    // ----------------------------------------------------------- write-back --
    assign wb_data = (wb_sel == `WB_MEM)   ? load_data :
                     (wb_sel == `WB_PC4)   ? pc_plus4  :
                     (wb_sel == `WB_ACCEL) ? accel_y   :
                                             alu_y;

endmodule
