`timescale 1ns/1ps
`default_nettype none
// 4-bit carry look-ahead adder, combinational.
// Mirrors the transistor design: every carry is a two-level sum of products
// (NOR-NOR in silicon) over generate g = a&b and transmit t = a|b, with c0 = cin.
// The sum uses the half-sum p = a^b. (t can replace p in carries: when g=1, t=1 adds nothing new.)
module cla4 (
    input  wire [3:0] a, b,
    input  wire       cin,
    output wire [3:0] sum,
    output wire       cout
);
    wire [3:0] g = a & b;
    wire [3:0] t = a | b;
    wire [3:0] p = a ^ b;
    wire [4:0] c;

    assign c[0] = cin;
    assign c[1] = g[0] | (t[0] & cin);
    assign c[2] = g[1] | (t[1] & g[0]) | (t[1] & t[0] & cin);
    assign c[3] = g[2] | (t[2] & g[1]) | (t[2] & t[1] & g[0]) | (t[2] & t[1] & t[0] & cin);
    assign c[4] = g[3] | (t[3] & g[2]) | (t[3] & t[2] & g[1]) | (t[3] & t[2] & t[1] & g[0])
                       | (t[3] & t[2] & t[1] & t[0] & cin);

    assign sum  = p ^ c[3:0];
    assign cout = c[4];
endmodule
`default_nettype wire
