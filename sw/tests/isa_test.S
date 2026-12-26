/* =============================================================================
 * isa_test.S - Self-checking test of every RV32I instruction (+ custom-0)
 *
 * x30 holds the current test number. On the first wrong result the program
 * writes (x30 << 1) | 1 to TOHOST, so the testbench prints which test failed.
 * If everything passes it writes 1.
 *
 * Covered: LUI AUIPC JAL JALR BEQ BNE BLT BGE BLTU BGEU LB LH LW LBU LHU
 *          SB SH SW ADDI SLTI SLTIU XORI ORI ANDI SLLI SRLI SRAI ADD SUB SLL
 *          SLT SLTU XOR SRL SRA OR AND FENCE(NOP) + x0 behaviour
 *          + CMUL CDOT4 CSAD4 (Phase 4 accelerator)
 * ===========================================================================*/

#define TOHOST 0x8000000C

/* register-register: rd = a OP b */
#define TEST_RR(n, inst, exp, a, b) \
    li x30, n; li x1, a; li x2, b; inst x3, x1, x2; li x29, exp; bne x3, x29, fail;

/* register-immediate: rd = a OP imm */
#define TEST_RI(n, inst, exp, a, imm) \
    li x30, n; li x1, a; inst x3, x1, imm; li x29, exp; bne x3, x29, fail;

/* branch must be taken */
#define TEST_BR_T(n, inst, a, b) \
    li x30, n; li x1, a; li x2, b; inst x1, x2, 1f; j fail; 1:

/* branch must NOT be taken */
#define TEST_BR_N(n, inst, a, b) \
    li x30, n; li x1, a; li x2, b; inst x1, x2, fail;

/* load: rd = MEM[base+off] */
#define TEST_LD(n, inst, exp, off, base) \
    li x30, n; la x1, base; inst x3, off(x1); li x29, exp; bne x3, x29, fail;

/* custom-0 accelerator op (funct3 = f) */
#define TEST_CU(n, f, exp, a, b) \
    li x30, n; li x1, a; li x2, b; .insn r 0x0B, f, 0, x3, x1, x2; \
    li x29, exp; bne x3, x29, fail;

    .section .text.start
    .globl _start
_start:

    /* -------------------------------------------------------- ADD / SUB */
    TEST_RR( 1, add,  0x00000000, 0x00000000, 0x00000000)
    TEST_RR( 2, add,  0x0000000a, 0x00000003, 0x00000007)
    TEST_RR( 3, add,  0x80000000, 0x7fffffff, 0x00000001)
    TEST_RR( 4, add,  0x00000000, 0xffffffff, 0x00000001)
    TEST_RR( 5, sub,  0xfffffffc, 0x00000003, 0x00000007)
    TEST_RR( 6, sub,  0x7fffffff, 0x80000000, 0x00000001)
    /* ------------------------------------------------------- logic */
    TEST_RR( 7, and,  0x0f000f00, 0xff00ff00, 0x0f0f0f0f)
    TEST_RR( 8, or,   0xff0fff0f, 0xff00ff00, 0x0f0f0f0f)
    TEST_RR( 9, xor,  0xf00ff00f, 0xff00ff00, 0x0f0f0f0f)
    /* ------------------------------------------------------- compare */
    TEST_RR(10, slt,  1, 0xffffffff, 0x00000001)
    TEST_RR(11, slt,  0, 0x00000001, 0xffffffff)
    TEST_RR(12, sltu, 0, 0xffffffff, 0x00000001)
    TEST_RR(13, sltu, 1, 0x00000001, 0xffffffff)
    TEST_RR(14, slt,  0, 0x00000005, 0x00000005)
    /* ------------------------------------------------------- shifts */
    TEST_RR(15, sll,  0x80000000, 0x00000001, 31)
    TEST_RR(16, sll,  0x00000010, 0x00000001, 36)      /* only rs2[4:0] used */
    TEST_RR(17, srl,  0x00000001, 0x80000000, 31)
    TEST_RR(18, sra,  0xffffffff, 0x80000000, 31)
    TEST_RR(19, sra,  0x07ffffff, 0x7fffffff, 4)
    TEST_RR(20, srl,  0x0fffffff, 0xffffffff, 4)

    /* ------------------------------------------------------- immediates */
    TEST_RI(21, addi,  0x00000800, 0x00000001, 2047)
    TEST_RI(22, addi,  0xfffff801, 0x00000001, -2048)
    TEST_RI(23, addi,  0x00000000, 0x00000001, -1)
    TEST_RI(24, slti,  1, 0xfffffff0, -1)
    TEST_RI(25, slti,  0, 0x00000000, -1)
    TEST_RI(26, sltiu, 1, 0x00000000, -1)              /* -1 -> 0xFFFFFFFF */
    TEST_RI(27, sltiu, 0, 0xffffffff, 1)
    TEST_RI(28, xori,  0xff00f00f, 0x00ff0ff0, -1)    /* xori -1 = NOT */
    TEST_RI(29, ori,   0xffffff0f, 0xff00ff00, -241)
    TEST_RI(30, andi,  0x00000700, 0xff00ff00, 0x70f)
    TEST_RI(31, slli,  0x80000000, 0x00000001, 31)
    TEST_RI(32, srli,  0x00ffffff, 0xffffffff, 8)
    TEST_RI(33, srai,  0xffffffff, 0xffffffff, 8)
    TEST_RI(34, srai,  0x00ffffff, 0x7fffffff, 7)
    /* addi must never turn into sub, even though instr[30] is set */
    TEST_RI(35, addi,  0x00000401, 0x00000001, 0x400)

    /* ------------------------------------------------------- LUI/AUIPC */
    li   x30, 36
    lui  x3, 0x12345
    li   x29, 0x12345000
    bne  x3, x29, fail

    li   x30, 37
1:  auipc x3, 0
    la   x29, 1b
    bne  x3, x29, fail

    li   x30, 38
2:  auipc x3, 1                    /* +0x1000 */
    la   x29, 2b
    li   x28, 0x1000
    add  x29, x29, x28
    bne  x3, x29, fail

    /* ------------------------------------------------------- x0 */
    li   x30, 39
    addi x0, x0, 123
    lui  x0, 0xfffff
    bne  x0, zero, fail

    /* ------------------------------------------------------- branches */
    TEST_BR_T(40, beq,  5, 5)
    TEST_BR_N(41, beq,  5, 6)
    TEST_BR_T(42, bne,  5, 6)
    TEST_BR_N(43, bne,  5, 5)
    TEST_BR_T(44, blt,  -1, 1)
    TEST_BR_N(45, blt,  1, -1)
    TEST_BR_N(46, blt,  3, 3)
    TEST_BR_T(47, bge,  1, -1)
    TEST_BR_T(48, bge,  3, 3)
    TEST_BR_N(49, bge,  -1, 1)
    TEST_BR_T(50, bltu, 1, -1)
    TEST_BR_N(51, bltu, -1, 1)
    TEST_BR_T(52, bgeu, -1, 1)
    TEST_BR_N(53, bgeu, 1, -1)
    TEST_BR_T(54, bgeu, 7, 7)

    /* backward branch: loop 10 times */
    li   x30, 55
    li   x5, 0
    li   x6, 10
3:  addi x5, x5, 1
    blt  x5, x6, 3b
    bne  x5, x6, fail

    /* ------------------------------------------------------- JAL / JALR */
    li   x30, 56
    la   x6, 4f
    jal  x5, 5f
4:  j    fail
5:  bne  x5, x6, fail             /* link = address after jal */

    li   x30, 57
    la   x7, 6f
    jalr x5, 0(x7)
7:  j    fail
6:  la   x6, 7b
    bne  x5, x6, fail

    li   x30, 58                   /* odd target: bit 0 must be cleared */
    la   x7, 8f
    jalr x5, 1(x7)
    j    fail
8:

    li   x30, 59                   /* rd == rs1: rs1 must be read first */
    la   x7, 9f
    jalr x7, 0(x7)
10: j    fail
9:  la   x6, 10b
    bne  x7, x6, fail

    li   x30, 60                   /* function call and return */
    li   a0, 20
    call double_it
    li   x29, 40
    bne  a0, x29, fail

    /* ------------------------------------------------------- loads */
    TEST_LD(61, lw,  0x00ff00ff, 0,  tdat)
    TEST_LD(62, lw,  0xff00ff00, 4,  tdat)
    TEST_LD(63, lw,  0x00ff00ff, -4, tdat2)
    TEST_LD(64, lb,  0xffffffff, 0,  tdat)
    TEST_LD(65, lb,  0x00000000, 1,  tdat)
    TEST_LD(66, lb,  0xfffffff0, 2,  tdat3)
    TEST_LD(67, lb,  0x00000000, 3,  tdat3)
    TEST_LD(68, lbu, 0x000000ff, 0,  tdat)
    TEST_LD(69, lbu, 0x000000f0, 2,  tdat3)
    TEST_LD(70, lh,  0x000000ff, 0,  tdat)
    TEST_LD(71, lh,  0xffffff00, 2,  tdat2)
    TEST_LD(72, lhu, 0x0000ff00, 2,  tdat2)
    TEST_LD(73, lhu, 0x0000f00f, 2,  tdat4)
    TEST_LD(74, lh,  0xfffff00f, 2,  tdat4)

    /* ------------------------------------------------------- stores */
    li   x30, 75                   /* SW */
    la   x1, buf
    li   x2, 0x12345678
    sw   x2, 0(x1)
    lw   x3, 0(x1)
    bne  x3, x2, fail

    li   x30, 76                   /* SB into every byte lane */
    li   x2, 0xaa
    sb   x2, 0(x1)
    li   x2, 0xbb
    sb   x2, 1(x1)
    li   x2, 0xcc
    sb   x2, 2(x1)
    li   x2, 0xdd
    sb   x2, 3(x1)
    lw   x3, 0(x1)
    li   x29, 0xddccbbaa
    bne  x3, x29, fail

    li   x30, 77                   /* SH upper half keeps the lower half */
    li   x2, 0xbeef
    sh   x2, 2(x1)
    lw   x3, 0(x1)
    li   x29, 0xbeefbbaa
    bne  x3, x29, fail

    li   x30, 78                   /* SH lower half */
    li   x2, 0x1234cafe           /* upper bits of rs2 must be ignored */
    sh   x2, 0(x1)
    lw   x3, 0(x1)
    li   x29, 0xbeefcafe
    bne  x3, x29, fail

    li   x30, 79                   /* store with negative offset */
    li   x2, 0x0badf00d
    sw   x2, -4(x1)
    lw   x3, -4(x1)
    bne  x3, x2, fail

    li   x30, 80                   /* load-use: result used immediately */
    lw   x3, 0(x1)
    addi x3, x3, 1
    li   x29, 0xbeefcaff
    bne  x3, x29, fail

    li   x30, 81                   /* FENCE behaves as NOP */
    fence
    li   x3, 1
    li   x29, 1
    bne  x3, x29, fail

    /* ------------------------------------------- Phase 4 accelerator */
    TEST_CU(82, 0, 0x242d2080, 0x12345678, 0x9abcdef0)    /* CMUL */
    TEST_CU(83, 0, 0xfff2d040, -7, 123456)                 /* CMUL neg */
    TEST_CU(84, 1, -60,        0xfc03fe01, 0x08f90605)    /* CDOT4 */
    TEST_CU(85, 1, 0x00010000, 0x80808080, 0x80808080)    /* CDOT4 4*(-128)^2 = 65536 */
    TEST_CU(86, 2, 527,        0x10ff0080, 0x2000ff7f)    /* CSAD4 */
    TEST_CU(87, 2, 0,          0xdeadbeef, 0xdeadbeef)    /* CSAD4 equal */

    /* ------------------------------------------------------- done */
pass:
    li   x1, 1
    li   x2, TOHOST
    sw   x1, 0(x2)
11: j    11b

fail:
    slli x1, x30, 1
    ori  x1, x1, 1
    li   x2, TOHOST
    sw   x1, 0(x2)
12: j    12b

double_it:
    add  a0, a0, a0
    ret

    .section .data
    .balign 4
tdat:   .word 0x00ff00ff
tdat2:  .word 0xff00ff00
tdat3:  .word 0x00f00ff0
tdat4:  .word 0xf00ff00f
        .word 0
buf:    .word 0, 0, 0, 0
