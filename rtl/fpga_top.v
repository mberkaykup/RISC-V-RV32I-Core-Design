`timescale 1ns / 1ps
// =============================================================================
// fpga_top.v - Board top level (Xilinx 7-series, e.g. Digilent Basys 3)
//  * 100 MHz board clock -> MMCM -> 25 MHz core clock
//  * Reset = centre button OR MMCM not locked, synchronised to the core clock
//  * 16 LEDs and UART TX (USB-UART bridge, 115200 8N1)
// =============================================================================
module fpga_top (
    input  wire        clk100,     // 100 MHz oscillator
    input  wire        btn_rst,    // centre push-button, active high
    output wire [15:0] led,
    output wire        uart_txd
);

    // ---------------------------------------------------- clock: 100 -> 25 --
    // VCO = 100 MHz * 10 = 1000 MHz (legal range 600-1200 MHz),
    // CLKOUT0 = 1000 / 40 = 25 MHz.
    wire clk_fb, clk25_unbuf, clk25, locked;

    MMCME2_BASE #(
        .CLKIN1_PERIOD   (10.0),
        .CLKFBOUT_MULT_F (10.0),
        .DIVCLK_DIVIDE   (1),
        .CLKOUT0_DIVIDE_F(40.0)
    ) u_mmcm (
        .CLKIN1   (clk100),
        .CLKFBIN  (clk_fb),
        .CLKFBOUT (clk_fb),
        .CLKOUT0  (clk25_unbuf),
        .LOCKED   (locked),
        .PWRDWN   (1'b0),
        .RST      (1'b0),
        .CLKFBOUTB(), .CLKOUT0B(), .CLKOUT1(), .CLKOUT1B(), .CLKOUT2(),
        .CLKOUT2B(), .CLKOUT3(), .CLKOUT3B(), .CLKOUT4(), .CLKOUT5(), .CLKOUT6()
    );

    BUFG u_bufg (.I(clk25_unbuf), .O(clk25));

    // ------------------------------------------------ reset synchroniser ----
    reg [2:0] rst_sync = 3'b111;
    always @(posedge clk25)
        rst_sync <= {rst_sync[1:0], btn_rst | ~locked};
    wire rst = rst_sync[2];

    // ------------------------------------------------------------- SoC ------
    soc_top #(
        .IMEM_INIT   ("imem.mem"),
        .DMEM_INIT   ("dmem.mem"),
        .CLKS_PER_BIT(217)              // 25 MHz / 115200
    ) u_soc (
        .i_clk(clk25), .i_rst(rst),
        .o_led(led), .o_uart_tx(uart_txd),
        .o_uart_wr(), .o_uart_byte(), .o_tohost_valid(), .o_tohost_data(),
        .o_pc()
    );

endmodule
