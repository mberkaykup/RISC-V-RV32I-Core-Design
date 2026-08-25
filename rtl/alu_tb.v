`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 25.08.2026 09:38:13
// Design Name: 
// Module Name: alu_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////




module alu_tb;

    reg  [3:0]  tb_alu_op;
    reg  [31:0] tb_a;
    reg  [31:0] tb_b;
    wire [31:0] tb_c;
    wire        tb_zero;

    // UUT
    alu uut (
        .i_alu_op (tb_alu_op),
        .i_a      (tb_a),
        .i_b      (tb_b),
        .o_c      (tb_c),
        .o_zero   (tb_zero)
    );

    initial begin
        // Wave Form
        $dumpfile("alu_tb.vcd");
        $dumpvars(0, alu_tb);

        $display("----------------------------------------");
        $display("  RISC-V 32-Bit ALU Test Baþlatýlýyor  ");
        $display("----------------------------------------");

        // TEST 1: ADD
        tb_a = 32'd15; tb_b = 32'd25; tb_alu_op = 4'b0000; #10;
        if (tb_c === 32'd40 && tb_zero === 1'b0)
            $display("[BAÞARILI] ADD: 15 + 25 = %d", tb_c);
        else
            $display("[HATA] ADD: Beklenen 40, Alýnan %d", tb_c);

        // TEST 2: SUB and Zero Flag
        tb_a = 32'd50; tb_b = 32'd50; tb_alu_op = 4'b0001; #10;
        if (tb_c === 32'd0 && tb_zero === 1'b1)
            $display("[BAÞARILI] SUB & ZERO: 50 - 50 = %d (Zero Flag = %b)", tb_c, tb_zero);
        else
            $display("[HATA] SUB & ZERO: Sonuç veya Zero bayraðý hatalý!");

        // TEST 3: AND
        tb_a = 32'hF0F0_FFFF; tb_b = 32'hFF00_FFFF; tb_alu_op = 4'b0010; #10;
        if (tb_c === 32'hF000_FFFF)
            $display("[BAÞARILI] AND: %h", tb_c);
        else
            $display("[HATA] AND: Beklenen F000FFFF, Alýnan %h", tb_c);

        // TEST 4: SLT
        tb_a = -32'd5; tb_b = 32'd10; tb_alu_op = 4'b0101; #10;
        if (tb_c === 32'd1)
            $display("[BAÞARILI] SLT (Signed): -5 < 10 => %d", tb_c);
        else
            $display("[HATA] SLT (Signed): Beklenen 1, Alýnan %d", tb_c);

        // TEST 5: SRL
        tb_a = 32'h8000_0000; tb_b = 32'd4; tb_alu_op = 4'b1000; #10;
        if (tb_c === 32'h0800_0000)
            $display("[BAÞARILI] SRL: %h", tb_c);
        else
            $display("[HATA] SRL: Beklenen 08000000, Alýnan %h", tb_c);

        // TEST 6: SRA
        tb_a = 32'h8000_0000; tb_b = 32'd4; tb_alu_op = 4'b1001; #10;
        if (tb_c === 32'hF800_0000)
            $display("[BAÞARILI] SRA (Arithmetic): %h", tb_c);
        else
            $display("[HATA] SRA: Beklenen F8000000, Alýnan %h", tb_c);

        $display("----------------------------------------");
        $display("       Tüm Testler Tamamlandý!          ");
        $display("----------------------------------------");
        $finish;
    end

endmodule


