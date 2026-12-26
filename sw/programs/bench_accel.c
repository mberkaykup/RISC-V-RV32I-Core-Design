/* bench_accel.c - Phase 4 benchmark: software vs custom hardware instructions
 *
 *  1) 32-bit multiply   : libgcc __mulsi3 (shift/add loop)  vs  CMUL
 *  2) int8 dot product  : byte-by-byte C loop               vs  CDOT4
 *  3) SAD (16x16 block) : byte-by-byte C loop               vs  CSAD4
 *
 * Each pair must produce identical results; the cycle counts show the speedup.
 */
#include "soc.h"

#define N 256

static int8_t  va[N] __attribute__((aligned(4))), vb[N] __attribute__((aligned(4)));             /* int8 vectors (e.g. NN weights) */
static uint8_t blk_a[256] __attribute__((aligned(4))), blk_b[256] __attribute__((aligned(4)));   /* two 16x16 pixel blocks */

static uint32_t seed = 0xC0FFEE;
static uint32_t rnd(void) { seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5; return seed; }

/* ------------------------------------------------ software versions -- */
static uint32_t __attribute__((noipa)) sw_mul_sum(const uint32_t *x, int n)
{
    uint32_t s = 0;
    for (int i = 0; i < n - 1; i++) s += x[i] * x[i + 1];   /* calls __mulsi3 */
    return s;
}

static int32_t __attribute__((noipa)) sw_dot(const int8_t *a, const int8_t *b, int n)
{
    int32_t s = 0;
    for (int i = 0; i < n; i++) s += (int32_t)a[i] * (int32_t)b[i];
    return s;
}

static uint32_t __attribute__((noipa)) sw_sad(const uint8_t *a, const uint8_t *b, int n)
{
    uint32_t s = 0;
    for (int i = 0; i < n; i++) s += (a[i] > b[i]) ? (uint32_t)(a[i] - b[i]) : (uint32_t)(b[i] - a[i]);
    return s;
}

/* ------------------------------------------------ hardware versions -- */
static uint32_t __attribute__((noipa)) hw_mul_sum(const uint32_t *x, int n)
{
    uint32_t s = 0;
    for (int i = 0; i < n - 1; i++) s += hw_mul(x[i], x[i + 1]);
    return s;
}

static int32_t __attribute__((noipa)) hw_dot(const int8_t *a, const int8_t *b, int n)
{
    const uint32_t *wa = (const uint32_t *)a, *wb = (const uint32_t *)b;
    int32_t s = 0;
    for (int i = 0; i < n / 4; i++) s += hw_dot4(wa[i], wb[i]);   /* 4 MACs / instr */
    return s;
}

static uint32_t __attribute__((noipa)) hw_sad(const uint8_t *a, const uint8_t *b, int n)
{
    const uint32_t *wa = (const uint32_t *)a, *wb = (const uint32_t *)b;
    uint32_t s = 0;
    for (int i = 0; i < n / 4; i++) s += hw_sad4(wa[i], wb[i]);
    return s;
}

/* ------------------------------------------------------------ report -- */
static int report(const char *name, uint32_t r_sw, uint32_t c_sw, uint32_t r_hw, uint32_t c_hw)
{
    uart_puts(name);
    uart_puts("  sw: "); print_udec(c_sw);
    uart_puts(" cyc  hw: "); print_udec(c_hw);
    uart_puts(" cyc  speedup: ");
    uint32_t x10 = (c_sw * 10u) / c_hw;               /* one decimal place */
    print_udec(x10 / 10u); uart_putc('.'); print_udec(x10 % 10u); uart_puts("x");
    if (r_sw != r_hw) {
        uart_puts("  MISMATCH sw="); print_hex(r_sw);
        uart_puts(" hw="); print_hex(r_hw); uart_puts("\n");
        return 1;
    }
    uart_puts("  [results match]\n");
    return 0;
}

static uint32_t words[N];

int main(void)
{
    for (int i = 0; i < N; i++) {
        uint32_t r = rnd();
        va[i] = (int8_t)r; vb[i] = (int8_t)(r >> 8);
        blk_a[i] = (uint8_t)(r >> 16); blk_b[i] = (uint8_t)(r >> 24);
        words[i] = rnd();
    }

    uart_puts("=== Phase 4: hardware accelerator benchmark ===\n");
    int err = 0;
    uint32_t t0, t1, t2, t3, r1, r2;

    t0 = cycles(); r1 = sw_mul_sum(words, 64); t1 = cycles();
    t2 = cycles(); r2 = hw_mul_sum(words, 64); t3 = cycles();
    err += report("MUL  x63  ", r1, t1 - t0, r2, t3 - t2);

    t0 = cycles(); r1 = (uint32_t)sw_dot(va, vb, N); t1 = cycles();
    t2 = cycles(); r2 = (uint32_t)hw_dot(va, vb, N); t3 = cycles();
    err += report("DOT  n=256", r1, t1 - t0, r2, t3 - t2);

    t0 = cycles(); r1 = sw_sad(blk_a, blk_b, 256); t1 = cycles();
    t2 = cycles(); r2 = hw_sad(blk_a, blk_b, 256); t3 = cycles();
    err += report("SAD 16x16 ", r1, t1 - t0, r2, t3 - t2);

    uart_puts(err ? "bench: ERRORS\n" : "bench: all results match\n");
    return err;
}
