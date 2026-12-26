/* start.S - C runtime start-up
 * 1) set stack pointer and global pointer
 * 2) clear .bss
 * 3) call main()
 * 4) report main's return value to TOHOST:  0 -> 1 (PASS), n -> (n<<1)|1
 */
    .section .text.start
    .globl _start
_start:
    .option push
    .option norelax
    la   gp, __global_pointer$
    .option pop
    la   sp, __stack_top

    la   t0, __bss_start
    la   t1, __bss_end
1:  bgeu t0, t1, 2f
    sw   zero, 0(t0)
    addi t0, t0, 4
    j    1b
2:
    call main

    slli a0, a0, 1
    ori  a0, a0, 1
    li   t0, 0x8000000C        /* TOHOST */
    sw   a0, 0(t0)
3:  j    3b
