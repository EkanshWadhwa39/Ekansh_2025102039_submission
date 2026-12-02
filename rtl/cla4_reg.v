`timescale 1ns/1ps
`default_nettype none
// Fig. 1(i): inputs registered, adder, outputs registered. Result appears two edges after the inputs are applied.
module cla4_reg (
    input  wire       clk,
    input  wire [3:0] a, b,
    input  wire       cin,
    output reg  [3:0] sum,
    output reg        cout
);
    reg  [3:0] ar, br;
    reg        cr;
    wire [3:0] s;
    wire       co;

    cla4 u (.a(ar), .b(br), .cin(cr), .sum(s), .cout(co));

    always @(posedge clk) begin
        {ar, br, cr} <= {a, b, cin};
        {cout, sum}  <= {co, s};
    end
endmodule
`default_nettype wire
