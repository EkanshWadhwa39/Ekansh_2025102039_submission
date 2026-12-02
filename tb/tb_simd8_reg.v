`timescale 1ns/1ps
`default_nettype none
// Exhaustive check of the registered SIMD adder: all 2^18 = 262,144 (simd_mode, a, b, cin), one per clock.
// Reference, independent of the design's equations:
//   mode 0: {cout, sum} = a + b + cin (cout0 not checked: internal carry, still exposed)
//   mode 1: low nibble = a[3:0]+b[3:0]+cin -> {cout0, sum[3:0]}; high nibble = a[7:4]+b[7:4]+0 -> {cout, sum[7:4]}
module tb_simd8_reg;
    reg        clk = 1'b0;
    reg  [7:0] a = 8'd0, b = 8'd0;
    reg        cin = 1'b0, mode = 1'b0;
    wire [7:0] sum;
    wire       cout, cout0;
    reg        m1, m2;              // mode of the vector 1 and 2 cycles ago
    reg  [4:0] lo1, lo2;            // mode-1 low-nibble result {cout0, sum[3:0]}
    reg  [4:0] hi1, hi2;            // mode-1 high-nibble result {cout, sum[7:4]}
    reg  [8:0] w1, w2;              // mode-0 result {cout, sum}
    integer i, checked = 0, errors = 0, leak_cases = 0;
    reg ok;

    simd8_reg dut (.clk(clk), .a(a), .b(b), .cin(cin), .simd_mode(mode), .sum(sum), .cout(cout), .cout0(cout0));

    always #5 clk = ~clk;
    initial begin #4000000; $display("TIMEOUT"); $finish; end

    initial begin
        for (i = 0; i < (1 << 18) + 2; i = i + 1) begin
            @(negedge clk);
            if (i >= 2) begin
                checked = checked + 1;
                ok = m2 ? ({cout0, sum[3:0]} === lo2 && {cout, sum[7:4]} === hi2)
                        : ({cout, sum} === w2);
                if (!ok) begin
                    errors = errors + 1;
                    if (errors <= 10) $display("MISMATCH vec=%0d mode=%b got cout=%b cout0=%b sum=%h", i - 2, m2, cout, cout0, sum);
                end
            end
            {m2, lo2, hi2, w2} = {m1, lo1, hi1, w1};
            {mode, a, b, cin} = i[17:0];
            m1  = mode;
            w1  = {1'b0, a} + {1'b0, b} + {8'd0, cin};
            lo1 = {1'b0, a[3:0]} + {1'b0, b[3:0]} + {4'd0, cin};
            hi1 = {1'b0, a[7:4]} + {1'b0, b[7:4]};
            if (mode && lo1[4]) leak_cases = leak_cases + 1;   // CLA0 carries: a leak would show here
        end
        $display("DONE simd8_reg checked=%0d errors=%0d mode1_vectors_with_CLA0_carry=%0d", checked, errors, leak_cases);
        $finish;
    end
endmodule
`default_nettype wire
