/* hello.c - First C program on the core.
 * Exercises function calls, recursion, the stack, global data, .bss and
 * division/multiplication through libgcc (software, since RV32I has no M).
 * Returns 0 only if every result is correct -> testbench prints PASS. */
#include "soc.h"

static const char *greeting = "Hello from the RV32I core!\n";
static int32_t table[8] = {3, -1, 4, -1, 5, -9, 2, 6};   /* .data */
static uint32_t scratch[16];                             /* .bss  */

static uint32_t fib(uint32_t n) { return n < 2 ? n : fib(n - 1) + fib(n - 2); }

static uint32_t gcd(uint32_t a, uint32_t b)
{
    while (b) { uint32_t t = a % b; a = b; b = t; }
    return a;
}

int main(void)
{
    int errors = 0;

    uart_puts(greeting);

    uint32_t f = fib(15);
    uart_puts("fib(15)       = "); print_udec(f); uart_puts("\n");
    if (f != 610) errors++;

    uint32_t g = gcd(1071, 462);
    uart_puts("gcd(1071,462) = "); print_udec(g); uart_puts("\n");
    if (g != 21) errors++;

    int32_t sum = 0;
    for (int i = 0; i < 8; i++) sum += table[i];
    uart_puts("sum(table)    = "); print_dec(sum); uart_puts("\n");
    if (sum != 9) errors++;

    int32_t p = -1234 * 5678;              /* compile-time constant */
    volatile int32_t a = -1234, b = 5678;  /* forces a runtime __mulsi3 */
    int32_t q = a * b;
    uart_puts("-1234*5678    = "); print_dec(q); uart_puts("\n");
    if (q != p) errors++;

    for (int i = 0; i < 16; i++) if (scratch[i] != 0) errors++;   /* bss cleared */

    uart_puts("cycle counter = "); print_udec(cycles()); uart_puts("\n");
    uart_puts(errors ? "hello: ERRORS\n" : "hello: all checks OK\n");
    return errors;
}
