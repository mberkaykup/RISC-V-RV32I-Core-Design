/* lib.c - Minimal console output over the memory-mapped UART */
#include "soc.h"

void uart_putc(char c)
{
    while (MMIO_UART & 1u) { }     /* wait while TX busy */
    MMIO_UART = (uint8_t)c;
}

void uart_puts(const char *s)
{
    while (*s) {
        if (*s == '\n') uart_putc('\r');
        uart_putc(*s++);
    }
}

void print_udec(uint32_t v)
{
    char buf[11];
    int i = 0;
    do { buf[i++] = (char)('0' + v % 10u); v /= 10u; } while (v);
    while (i) uart_putc(buf[--i]);
}

void print_dec(int32_t v)
{
    if (v < 0) { uart_putc('-'); print_udec((uint32_t)(-(v + 1)) + 1u); }
    else       print_udec((uint32_t)v);
}

void print_hex(uint32_t v)
{
    static const char hex[] = "0123456789abcdef";
    uart_puts("0x");
    for (int s = 28; s >= 0; s -= 4) uart_putc(hex[(v >> s) & 0xF]);
}
