/* sort.c - Sorts 64 pseudo-random numbers with quicksort and checks the
 * result. A heavier test of loads/stores, signed compares and recursion. */
#include "soc.h"

#define N 64
static int32_t data[N];

static uint32_t lcg_state = 12345;
static uint32_t lcg(void)
{
    /* xorshift (no multiply needed) */
    lcg_state ^= lcg_state << 13;
    lcg_state ^= lcg_state >> 17;
    lcg_state ^= lcg_state << 5;
    return lcg_state;
}

static void quicksort(int32_t *v, int lo, int hi)
{
    if (lo >= hi) return;
    int32_t pivot = v[(lo + hi) / 2];
    int i = lo, j = hi;
    while (i <= j) {
        while (v[i] < pivot) i++;
        while (v[j] > pivot) j--;
        if (i <= j) { int32_t t = v[i]; v[i] = v[j]; v[j] = t; i++; j--; }
    }
    quicksort(v, lo, j);
    quicksort(v, i, hi);
}

int main(void)
{
    int64_t checksum_before = 0, checksum_after = 0;
    for (int i = 0; i < N; i++) {
        data[i] = (int32_t)lcg() >> 8;          /* signed values */
        checksum_before += data[i];
    }

    uint32_t t0 = cycles();
    quicksort(data, 0, N - 1);
    uint32_t t1 = cycles();

    int errors = 0;
    for (int i = 0; i < N; i++) {
        checksum_after += data[i];
        if (i && data[i - 1] > data[i]) errors++;
    }
    if (checksum_before != checksum_after) errors++;

    uart_puts("quicksort of "); print_udec(N); uart_puts(" ints: ");
    print_udec(t1 - t0); uart_puts(" cycles\n");
    uart_puts("min = "); print_dec(data[0]);
    uart_puts(", max = "); print_dec(data[N - 1]); uart_puts("\n");
    uart_puts(errors ? "sort: ERRORS\n" : "sort: sorted correctly\n");
    return errors;
}
