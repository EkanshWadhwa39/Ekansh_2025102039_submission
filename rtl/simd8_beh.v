`timescale 1ns/1ps
`default_nettype none
// Behavioural SIMD 8-bit adder: what the adder does, with no carry equations.
// simd_mode = 0: one 8-bit add. simd_mode = 1: two independent 4-bit adds, upper carry-in = 0.
module simd8_beh (
    input  wire [7:0] a, b,
    input  wire       cin,
    input  wire       simd_mode,
    output reg  [7:0] sum,
    output reg        cout,
    output reg        cout0
);
    always @* begin
        {cout0, sum[3:0]} = {1'b0, a[3:0]} + {1'b0, b[3:0]} + {4'b0, cin};
        if (simd_mode)
            {cout, sum[7:4]} = {1'b0, a[7:4]} + {1'b0, b[7:4]};
        else
            {cout, sum[7:4]} = {1'b0, a[7:4]} + {1'b0, b[7:4]} + {4'b0, cout0};
    end
endmodule
`default_nettype wire
