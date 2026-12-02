`timescale 1ns/1ps
`default_nettype none
// Boolean board wrapper for rtl/cla4_reg.v.
// sw[3:0] = A, sw[7:4] = B. Cin from btn[1] (step mode) or auto-toggling (run modes).
// LEDs: [3:0] sum, [8] cout, [10] cin, [12] adder clock, [15:14] rate.
// Display (digit 7..0): 0 A 0 B Cin Cout sum_hi(0) sum.  Sum shown is the registered output.
// Optional defines: ONE_SEG_BUS (board has a single segment bus), NOSCOPE (no header pins).
module top_cla4 #(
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
    output wire [3:0]  scope,   // {cout, sum[3], cin, aclk}
`endif
    output wire [7:0]  an
);
    wire       aclk, cin, mode, cout;
    wire [1:0] rate;
    wire [3:0] sum;

    board_ctrl #(.DIV_SLOW(DIV_SLOW), .DIV_FAST(DIV_FAST), .DIV_DB(DIV_DB)) ctrl (
        .clk(clk), .btn(btn), .aclk(aclk), .cin(cin), .mode(mode), .rate(rate));

    cla4_reg dut (.clk(aclk), .a(sw[3:0]), .b(sw[7:4]), .cin(cin), .sum(sum), .cout(cout));

    sevenseg #(.SCAN(SCAN)) disp (
        .clk(clk),
        .hex({4'h0, sw[3:0], 4'h0, sw[7:4], 3'b000, cin, 3'b000, cout, 4'h0, sum}),
        .seg(seg0), .an(an));

    assign led = {rate, 1'b0, aclk, 1'b0, cin, 1'b0, cout, 4'b0000, sum};
`ifndef ONE_SEG_BUS
    assign seg1 = seg0;
`endif
`ifndef NOSCOPE
    assign scope = {cout, sum[3], cin, aclk};
`endif
endmodule
`default_nettype wire
