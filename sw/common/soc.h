/* soc.h - Hardware access helpers for the RV32I SoC */
#ifndef SOC_H
#define SOC_H

#include <stdint.h>

#define MMIO_LED    (*(volatile uint32_t *)0x80000000u)
#define MMIO_UART   (*(volatile uint32_t *)0x80000004u)
#define MMIO_CYCLE  (*(volatile uint32_t *)0x80000008u)

static inline uint32_t cycles(void) { return MMIO_CYCLE; }
static inline void     set_leds(uint32_t v) { MMIO_LED = v; }

/* ---- Phase 4 accelerator: custom-0 instructions ------------------------ */
static inline uint32_t hw_mul(uint32_t a, uint32_t b)
{
    uint32_t r;
    __asm__ volatile (".insn r 0x0B, 0, 0, %0, %1, %2" : "=r"(r) : "r"(a), "r"(b));
    return r;
}

/* 4-lane signed int8 dot product: sum a.b[k] * b.b[k] */
static inline int32_t hw_dot4(uint32_t a, uint32_t b)
{
    int32_t r;
    __asm__ volatile (".insn r 0x0B, 1, 0, %0, %1, %2" : "=r"(r) : "r"(a), "r"(b));
    return r;
}

/* 4-lane unsigned sum of absolute differences */
static inline uint32_t hw_sad4(uint32_t a, uint32_t b)
{
    uint32_t r;
    __asm__ volatile (".insn r 0x0B, 2, 0, %0, %1, %2" : "=r"(r) : "r"(a), "r"(b));
    return r;
}

/* ---- tiny console library (lib.c) -------------------------------------- */
void uart_putc(char c);
void uart_puts(const char *s);
void print_dec(int32_t v);
void print_udec(uint32_t v);
void print_hex(uint32_t v);

#endif
