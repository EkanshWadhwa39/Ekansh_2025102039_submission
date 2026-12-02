`timescale 1ns/1ps
`default_nettype none
// 8-digit hex display, one digit lit at a time. Common anode: an and seg active low.
// hex[31:28] is digit 7 (an[7]), hex[3:0] is digit 0. seg[0..6] = a..g, seg[7] = dp (kept off).
module sevenseg #(
    parameter SCAN = 14        // 2^14 x 10 ns = 164 us per digit, 763 Hz refresh
) (
    input  wire        clk,
    input  wire [31:0] hex,
    output reg  [7:0]  seg = 8'hff,
    output reg  [7:0]  an  = 8'hff
);
    reg  [SCAN+2:0] cnt = 0;
    wire [2:0] d = cnt[SCAN+2:SCAN];

    function [6:0] font(input [3:0] h);   // gfedcba, 1 = segment on
        case (h)
            4'h0: font = 7'h3f; 4'h1: font = 7'h06; 4'h2: font = 7'h5b; 4'h3: font = 7'h4f;
            4'h4: font = 7'h66; 4'h5: font = 7'h6d; 4'h6: font = 7'h7d; 4'h7: font = 7'h07;
            4'h8: font = 7'h7f; 4'h9: font = 7'h6f; 4'ha: font = 7'h77; 4'hb: font = 7'h7c;
            4'hc: font = 7'h39; 4'hd: font = 7'h5e; 4'he: font = 7'h79; default: font = 7'h71;
        endcase
    endfunction

    always @(posedge clk) begin
        cnt <= cnt + 1'b1;
        an  <= ~(8'd1 << d);
        seg <= {1'b1, ~font(hex[d*4 +: 4])};
    end
endmodule
`default_nettype wire
