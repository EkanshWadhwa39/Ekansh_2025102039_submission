`timescale 1ns/1ps
`default_nettype none
// Boolean board wrapper for rtl/simd8_reg.v.
// sw[7:0] = A, sw[15:8] = B (18 inputs > 16 switches, so Cin and SIMD_MODE come from buttons:
// btn[1] toggles Cin (step mode; auto-toggles in run modes), btn[2] toggles SIMD_MODE).
// LEDs: [7:0] sum, [8] cout, [9] cout0, [10] cin, [11] simd_mode, [12] adder clock, [15:14] rate.
// Display (digit 7..0): A_hi A_lo B_hi B_lo Cin Cout sum_hi sum_lo.  Sum shown is the registered output.
module top_simd8 #(
    parameter DIV_SLOW = 25, DIV_FAST = 16, DIV_DB = 19, SCAN = 14
) (
    input  wire        clk,
    input  wire [15:0] sw,
    input  wire [3:0]  btn,
    output wire [15:0] led,
    output wire [7:0]  seg0,
`ifndef ONE_SEG_BUS
    output wire [7:0]  seg1,
`endif
`ifndef NOSCOPE
    output wire [3:0]  scope,   // {cout, sum[7], cin, aclk}
`endif
    output wire [7:0]  an
);
    wire       aclk, cin, mode, cout, cout0;
    wire [1:0] rate;
    wire [7:0] sum;

    board_ctrl #(.DIV_SLOW(DIV_SLOW), .DIV_FAST(DIV_FAST), .DIV_DB(DIV_DB)) ctrl (
        .clk(clk), .btn(btn), .aclk(aclk), .cin(cin), .mode(mode), .rate(rate));

    simd8_reg dut (.clk(aclk), .a(sw[7:0]), .b(sw[15:8]), .cin(cin), .simd_mode(mode),
                   .sum(sum), .cout(cout), .cout0(cout0));

    sevenseg #(.SCAN(SCAN)) disp (
        .clk(clk),
        .hex({sw[7:0], sw[15:8], 3'b000, cin, 3'b000, cout, sum}),
        .seg(seg0), .an(an));

    assign led = {rate, 1'b0, aclk, mode, cin, cout0, cout, sum};
`ifndef ONE_SEG_BUS
    assign seg1 = seg0;
`endif
`ifndef NOSCOPE
    assign scope = {cout, sum[7], cin, aclk};
`endif
endmodule
`default_nettype wire
