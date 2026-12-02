`timescale 1ns/1ps
`default_nettype none
// Registered SIMD 8-bit adder, same register boundary as Fig. 1(i). simd_mode is registered with the data.
module simd8_reg (
    input  wire       clk,
    input  wire [7:0] a, b,
    input  wire       cin,
    input  wire       simd_mode,
    output reg  [7:0] sum,
    output reg        cout,
    output reg        cout0
);
    reg  [7:0] ar, br;
    reg        cr, mr;
    wire [7:0] s;
    wire       co, co0;

    simd8 u (.a(ar), .b(br), .cin(cr), .simd_mode(mr), .sum(s), .cout(co), .cout0(co0));

    always @(posedge clk) begin
        {ar, br, cr, mr}   <= {a, b, cin, simd_mode};
        {cout, cout0, sum} <= {co, co0, s};
    end
endmodule
`default_nettype wire
