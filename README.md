# RISC-V-RV32I-Core-Design
32-Bit RISC-V (RV32I) Soft-Core Processor &amp; Custom Hardware Accelerator in Verilog


This repository contains an open-source 32-bit RISC-V processor core (RV32I ISA) designed in Verilog HDL from scratch. The design targets FPGA implementation and will include a custom Hardware Accelerator module.

Project Architecture & Roadmap

- [x] **Phase 1:Datapath Components**
  - [x] 32-bit Parametric ALU (Arithmetic Logic Unit) with Signed/Unsigned Operations
  - [ ] 32 x 32-bit Register File (In Progress)
  - [ ] Immediate Generator
- [ ] **Phase 2: Single-Cycle CPU Core & Control Unit**
- [ ] **Phase 3: BRAM Integration & C Toolchain Execution**
- [ ] **Phase 4: Custom Hardware Accelerator Integration**

Modules Overview

1. Arithmetic Logic Unit (ALU)
- **Data Width:** 32-bit
- **Supported Operations:** 
  - Arithmetic: `ADD`, `SUB`
  - Logic: `AND`, `OR`, `XOR`
  - Comparison: `SLT` (Signed), `SLTU` (Unsigned)
  - Shift: `SLL` (Logical Left), `SRL` (Logical Right), `SRA` (Arithmetic Right)
- **Flags:** `o_zero` output for branch evaluation.
