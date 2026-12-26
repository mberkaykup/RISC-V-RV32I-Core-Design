/* Linker script for the RV32I SoC (Harvard: separate IMEM and DMEM).
 * Code goes to IMEM, everything the program reads or writes as data goes to
 * DMEM. The DMEM image (rodata + initialised data) is preloaded into the BRAM,
 * so no copy loop is needed at start-up. */
OUTPUT_ARCH("riscv")
ENTRY(_start)

MEMORY
{
    IMEM (rx) : ORIGIN = 0x00000000, LENGTH = 16K
    DMEM (rw) : ORIGIN = 0x00010000, LENGTH = 16K
}

SECTIONS
{
    .text : {
        *(.text.start)
        *(.text .text.*)
    } > IMEM

    .rodata : {
        *(.rodata .rodata.*)
        *(.srodata .srodata.*)
    } > DMEM

    .data : {
        *(.data .data.*)
        __global_pointer$ = . + 0x800;
        *(.sdata .sdata.*)
    } > DMEM

    .bss (NOLOAD) : {
        __bss_start = .;
        *(.sbss .sbss.*)
        *(.bss .bss.*)
        *(COMMON)
        . = ALIGN(4);
        __bss_end = .;
    } > DMEM

    __stack_top = ORIGIN(DMEM) + LENGTH(DMEM);

    /DISCARD/ : { *(.eh_frame*) *(.comment) }
}
