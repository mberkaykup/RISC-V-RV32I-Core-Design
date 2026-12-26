/* demo.c - Default FPGA image.
 * Prints a banner and a quick self-test over the UART (115200 8N1), then
 * runs a "knight rider" pattern on the 16 LEDs forever.
 * The upper LED shows the self-test result: all-on blink = PASS. */
#include "soc.h"

static void delay(uint32_t n) { while (n--) __asm__ volatile ("nop"); }

int main(void)
{
    uart_puts("\n==================================\n");
    uart_puts(" RV32I soft-core on FPGA  @25 MHz\n");
    uart_puts("==================================\n");

    /* quick self-test: hardware vs software results */
    int ok = 1;
    volatile uint32_t a = 123456, b = 789;
    if (hw_mul(a, b) != a * b) ok = 0;
    if (hw_dot4(0xfc03fe01u, 0x08f90605u) != -60) ok = 0;
    if (hw_sad4(0x10ff0080u, 0x2000ff7fu) != 527) ok = 0;

    uart_puts("self-test: ");
    uart_puts(ok ? "PASS\n" : "FAIL\n");

    /* blink all LEDs 3 times on PASS, LED pattern 0xAAAA on FAIL */
    for (int i = 0; i < 3; i++) {
        set_leds(ok ? 0xFFFF : 0xAAAA); delay(1500000);
        set_leds(0);                    delay(1500000);
    }

    uint32_t pos = 0, dir = 1, n = 0;
    for (;;) {
        set_leds(1u << pos);
        delay(400000);
        if (pos == 15) dir = 0;
        if (pos == 0)  dir = 1;
        pos = dir ? pos + 1 : pos - 1;
        if (++n % 30 == 0) {
            uart_puts("uptime cycles: "); print_udec(cycles()); uart_puts("\n");
        }
    }
    return 0;
}
