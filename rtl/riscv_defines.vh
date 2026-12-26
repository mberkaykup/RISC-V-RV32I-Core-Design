// =============================================================================
// riscv_defines.vh
// Shared constants for the RV32I core: ALU op codes, opcodes, control encodings
// and the memory map. Every module that needs them includes this one file, so
// the encodings live in exactly one place.
// =============================================================================
`ifndef RISCV_DEFINES_VH
`define RISCV_DEFINES_VH

`define DATA_WIDTH 32

// ---------------------------------------------------------------- ALU ops ----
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

// ------------------------------------------------------- RV32I opcodes -------
`define OPC_LUI       7'b0110111
`define OPC_AUIPC     7'b0010111
`define OPC_JAL       7'b1101111
`define OPC_JALR      7'b1100111
`define OPC_BRANCH    7'b1100011
`define OPC_LOAD      7'b0000011
`define OPC_STORE     7'b0100011
`define OPC_OP_IMM    7'b0010011
`define OPC_OP        7'b0110011
`define OPC_FENCE     7'b0001111
`define OPC_SYSTEM    7'b1110011
`define OPC_CUSTOM0   7'b0001011   // Phase 4: hardware accelerator instructions

// ------------------------------------------------- immediate formats ---------
`define IMM_I  3'd0
`define IMM_S  3'd1
`define IMM_B  3'd2
`define IMM_U  3'd3
`define IMM_J  3'd4

// ------------------------------------------- ALU operand-A select ------------
`define ASEL_RS1   2'd0
`define ASEL_PC    2'd1
`define ASEL_ZERO  2'd2

// ---------------------------------------------- ALU-control class ------------
`define ALUCLS_ADD  2'd0   // loads, stores, JALR, LUI, AUIPC: always add
`define ALUCLS_OP   2'd1   // R-type: funct3 + funct7[5]
`define ALUCLS_IMM  2'd2   // I-type ALU: funct3 (+ funct7[5] for SRAI)

// ------------------------------------------------ write-back select ----------
`define WB_ALU    2'd0
`define WB_MEM    2'd1
`define WB_PC4    2'd2
`define WB_ACCEL  2'd3

// ------------------------------------------------------- memory map ----------
// 0x0000_0000  IMEM  (instructions, 16 KiB)
// 0x0001_0000  DMEM  (data + stack, 16 KiB)
// 0x8000_0000  MMIO
`define MMIO_LED     32'h8000_0000   // R/W : LEDs
`define MMIO_UART    32'h8000_0004   // W: send byte, R: bit0 = TX busy
`define MMIO_CYCLE   32'h8000_0008   // R   : free-running cycle counter
`define MMIO_TOHOST  32'h8000_000C   // W   : end-of-test code (1 = PASS)

`endif
