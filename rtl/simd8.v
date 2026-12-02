`timescale 1ns/1ps
`default_nettype none
// SIMD-reconfigurable 8-bit adder from two cla4 instances.
// simd_mode = 0: one 8-bit add, CLA0's carry feeds CLA1.
// simd_mode = 1: carry-gating cell forces the inter-block carry to 0 -> two independent 4-bit adds.
module simd8 (
    input  wire [7:0] a, b,
    input  wire       cin,
    input  wire       simd_mode,
    output wire [7:0] sum,
    output wire       cout,    // CLA1 carry: 8-bit carry in mode 0, upper-nibble carry in mode 1
    output wire       cout0    // CLA0 carry: lower-nibble carry (meaningful in mode 1)
);
    wire c4_gated = cout0 & ~simd_mode;   // carry-gating cell (an AND with inverted mode)

    cla4 cla0 (.a(a[3:0]), .b(b[3:0]), .cin(cin),      .sum(sum[3:0]), .cout(cout0));
    cla4 cla1 (.a(a[7:4]), .b(b[7:4]), .cin(c4_gated), .sum(sum[7:4]), .cout(cout));
endmodule
`default_nettype wire
