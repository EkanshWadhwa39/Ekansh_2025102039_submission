`timescale 1ns/1ps
`default_nettype none
// Exhaustive equivalence: dataflow simd8 (built from two cla4) against behavioural simd8_beh.
// Mode 0 with the upper nibble zero also covers the 4-bit cla4 alone.
module tb_equiv;
    reg  [7:0] a, b;
    reg        cin, mode;
    wire [7:0] s_df, s_bh;
    wire       c_df, c_bh, c0_df, c0_bh;
    integer i, checked = 0, errors = 0;

    simd8     dut (.a(a), .b(b), .cin(cin), .simd_mode(mode), .sum(s_df), .cout(c_df), .cout0(c0_df));
    simd8_beh ref_ (.a(a), .b(b), .cin(cin), .simd_mode(mode), .sum(s_bh), .cout(c_bh), .cout0(c0_bh));

    initial begin
        for (i = 0; i < (1 << 18); i = i + 1) begin
            {mode, cin, b, a} = i[17:0];
            #1;
            checked = checked + 1;
            if ({c_df, c0_df, s_df} !== {c_bh, c0_bh, s_bh}) begin
                errors = errors + 1;
                if (errors < 10) $display("MISMATCH a=%h b=%h cin=%b mode=%b", a, b, cin, mode);
            end
        end
        $display("DONE checked=%0d errors=%0d", checked, errors);
        $finish;
    end
endmodule
`default_nettype wire
