`timescale 1ns / 1ps
// =============================================================================
// uart_tx.v - 8N1 UART transmitter
// CLKS_PER_BIT = f_clk / baud  (25 MHz / 115200 ~= 217)
// Frame: start bit (0), 8 data bits LSB first, stop bit (1).
// =============================================================================
module uart_tx #(
    parameter CLKS_PER_BIT = 217
) (
    input  wire       i_clk,
    input  wire       i_rst,
    input  wire       i_valid,        // pulse: send i_data
    input  wire [7:0] i_data,
    output reg        o_tx,
    output wire       o_busy
);

    reg [3:0]  bit_idx;               // 0 = start, 1..8 = data, 9 = stop
    reg [15:0] clk_cnt;
    reg [9:0]  shifter;
    reg        busy;

    assign o_busy = busy;

    always @(posedge i_clk) begin
        if (i_rst) begin
            o_tx <= 1'b1; busy <= 1'b0; bit_idx <= 0; clk_cnt <= 0;
        end else if (!busy) begin
            o_tx <= 1'b1;
            if (i_valid) begin
                shifter <= {1'b1, i_data, 1'b0};   // stop, data, start
                busy    <= 1'b1;
                bit_idx <= 0;
                clk_cnt <= 0;
            end
        end else begin
            o_tx <= shifter[bit_idx];
            if (clk_cnt == CLKS_PER_BIT - 1) begin
                clk_cnt <= 0;
                if (bit_idx == 4'd9) busy <= 1'b0;
                else                 bit_idx <= bit_idx + 1'b1;
            end else begin
                clk_cnt <= clk_cnt + 1'b1;
            end
        end
    end

endmodule
