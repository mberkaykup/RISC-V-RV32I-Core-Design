# RISC-V RV32I Core Design

A 32-bit single-cycle RISC-V (RV32I) soft-core processor written in Verilog from scratch, with a small SoC around it (block-RAM memories, UART, LEDs, cycle counter), a C toolchain flow, and a custom hardware accelerator reached through the RISC-V `custom-0` opcode.

## Roadmap

- [x] **Phase 1: Datapath components**
  - [x] 32-bit ALU with signed/unsigned operations
  - [x] 32 x 32-bit register file (2 read ports, 1 write port, x0 hard-wired to 0)
  - [x] Immediate generator (I/S/B/U/J)
- [x] **Phase 2: Single-cycle CPU core and control unit**: all 37 RV32I user-level instructions except ECALL/EBREAK/FENCE, which execute as NOPs
- [x] **Phase 3: BRAM integration and C toolchain**: GCC-compiled C programs run from block RAM, with output over UART
- [x] **Phase 4: Custom hardware accelerator**: `CMUL`, `CDOT4`, `CSAD4` instructions

## Architecture

```
            +-------------------------------- riscv_core ---------------------------------+
  IMEM ---> | instr -> control_unit -> alu_control                                       |
 (BRAM,     |      \-> regfile (rs1, rs2) ---> ALU --------------+--> DMEM addr          |
  posedge)  |      \-> imm_gen ---------------/  branch_unit ----+--> pc_next            |
            |                          accel_unit (custom-0) ----+                       |
            |  write-back mux: ALU | load data (LSU) | PC+4 | accel ---> regfile         |
            +----------------------------------------------------------------------------+
                                   |                     ^
                          DMEM (BRAM, negedge) / MMIO ---+
```

* **Single-cycle with block RAM.** IMEM is a synchronous BRAM addressed with `pc_next`, so its output during a cycle is the instruction at `PC`. DMEM is a BRAM clocked on the negative edge: the address is computed in the first half of the cycle, and the data is written back at the next rising edge.
* **Load/store unit**: byte enables for SB/SH/SW, plus lane select and sign/zero extension for LB/LH/LW/LBU/LHU.
* **Separate branch comparator**: BEQ/BNE/BLT/BGE/BLTU/BGEU.

### Memory map

| Address        | Size   | Description                                    |
|----------------|--------|------------------------------------------------|
| `0x0000_0000`  | 16 KiB | IMEM (code)                                    |
| `0x0001_0000`  | 16 KiB | DMEM (rodata, data, bss, stack)                |
| `0x8000_0000`  | 4 B    | LED register (R/W)                             |
| `0x8000_0004`  | 4 B    | UART TX (W: send byte, R: bit 0 = busy)        |
| `0x8000_0008`  | 4 B    | Cycle counter (R)                              |
| `0x8000_000C`  | 4 B    | TOHOST, simulation only (W: 1 = PASS, `(n<<1)\|1` = FAIL in test n) |

### Phase 4: custom instructions (opcode `0001011`, R-type)

| funct3 | Instruction | Operation |
|--------|-------------|-----------|
| `000`  | `CMUL rd, rs1, rs2`  | `rd = (rs1 * rs2)[31:0]` (RV32I has no multiply) |
| `001`  | `CDOT4 rd, rs1, rs2` | 4-lane signed int8 dot product (int8 neural-network kernels) |
| `010`  | `CSAD4 rd, rs1, rs2` | 4-lane unsigned sum of absolute differences (image and video kernels) |

From C, the instructions are wrapped in `sw/common/soc.h` (`hw_mul`, `hw_dot4`, `hw_sad4`) using `.insn r 0x0B, funct3, 0, rd, rs1, rs2`.

## Results

| Test | Result |
|------|--------|
| ALU testbench: directed edge cases plus 2000 random vectors against a reference model | 2022/2022 pass |
| Register file testbench | 67/67 pass |
| Immediate generator testbench: real encodings from the GNU assembler | 16/16 pass |
| `isa_test.S`: 87 self-checking tests covering every RV32I instruction and the custom instructions | PASS |
| `hello.c`: recursion, libgcc multiply/divide, `.data`/`.bss` | PASS |
| `sort.c`: quicksort of 64 signed integers | PASS |

Accelerator benchmark (`bench_accel.c`, cycles measured on the core; software and hardware results are identical):

| Kernel | Software | Hardware | Speedup |
|--------|---------:|---------:|--------:|
| 63 x 32-bit multiply-accumulate | 11225 | 450 | **24.9x** |
| int8 dot product, n = 256       | 32648 | 524 | **62.3x** |
| SAD of a 16x16 pixel block      |  2191 | 524 | **4.1x**  |

Implementation results (Vivado 2022.1, Artix-7 `xc7a35tcpg236-1`, 25 MHz core clock):

| Resource / metric | Value |
|---|---|
| LUTs | ~1700 (~8 %) |
| Flip-flops | 160 |
| Block RAM (RAMB36) | 8 (16 KiB IMEM + 16 KiB DMEM) |
| DSP48E1 | 3 (accelerator multipliers) |
| Setup slack (WNS) | +3.08 ns: timing met |
| Hold slack (WHS) | +0.07 ns |
| Critical path | IMEM BRAM output → DMEM write enable (half-cycle path into the negedge-clocked DMEM) |

The same `isa_test` and `bench_accel` simulations give identical cycle counts in Vivado xsim and in Icarus Verilog.

## Repository layout

```
rtl/            Verilog sources (core, memories, peripherals, FPGA top)
tb/             Testbenches (unit tests + system testbench tb_soc.v)
sw/common/      start.S, linker script, tiny console library, soc.h
sw/tests/       isa_test.S - RV32I instruction test
sw/programs/    hello.c, sort.c, bench_accel.c, demo.c (FPGA demo)
sw/prebuilt/    compiled memory images (so Vivado users need no toolchain)
tools/          bin2mem.py (binary -> $readmemh image)
fpga/           Basys 3 constraints and the Vivado project script
```

## Running

### Vivado (Windows or Linux, no RISC-V toolchain needed)

In the Vivado Tcl Console:

```tcl
cd <repo>/fpga/scripts
source create_project.tcl
load_program isa_test     ;# or: hello, sort, bench_accel, demo
run_sim                   ;# prints the program output and *** PASS ***
run_unit_tests            ;# ALU / register file / immediate generator testbenches
load_program demo
build_bitstream           ;# Basys 3 bitstream; UART at 115200 8N1
```

### Open-source flow (Icarus Verilog + RISC-V GCC)

```sh
make all-tests            # unit tests, ISA test, all C programs
make sim P=bench_accel    # one program
make prebuilt             # rebuild sw/prebuilt after changing software
```

Requires `iverilog`, `riscv64-unknown-elf-gcc` and `python3`.

## License

MIT
