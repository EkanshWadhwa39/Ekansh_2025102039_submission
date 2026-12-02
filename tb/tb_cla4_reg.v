`timescale 1ns/1ps
`default_nettype none
// Exhaustive check of the registered 4-bit CLA: all 2^9 = 512 (a, b, cin), one per clock.
// Inputs change on negedge; each result is checked two posedges later against a + b + cin.
module tb_cla4_reg;
    reg        clk = 1'b0;
    reg  [3:0] a = 4'd0, b = 4'd0;
    reg        cin = 1'b0;
    wire [3:0] sum;
    wire       cout;
    reg  [4:0] exp1, exp2;          // expected results for the vectors applied 1 and 2 cycles ago
    integer i, checked = 0, errors = 0;

    cla4_reg dut (.clk(clk), .a(a), .b(b), .cin(cin), .sum(sum), .cout(cout));

    always #5 clk = ~clk;
    initial begin #100000; $display("TIMEOUT"); $finish; end

    initial begin
        for (i = 0; i < 512 + 2; i = i + 1) begin
            @(negedge clk);
            if (i >= 2) begin
                checked = checked + 1;
                if ({cout, sum} !== exp2) begin
                    errors = errors + 1;
                    $display("MISMATCH vec=%0d got=%b exp=%b", i - 2, {cout, sum}, exp2);
                end
            end
            exp2 = exp1;
            {a, b, cin} = i[8:0];
            exp1 = {1'b0, a} + {1'b0, b} + {4'd0, cin};
        end
        $display("DONE cla4_reg checked=%0d errors=%0d", checked, errors);
        $finish;
    end
endmodule
`default_nettype wire
