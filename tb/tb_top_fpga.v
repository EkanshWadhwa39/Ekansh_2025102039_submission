`timescale 1ns/1ps
`default_nettype none
// Board wrappers top_cla4 and top_simd8, with short dividers so the sim is fast.
// Step mode: LEDs and decoded 7-segment digits vs an independent a+b+cin reference.
// Run modes: Cin must auto-toggle and outputs must follow the inputs captured one adder clock earlier.
// Buttons are driven with contact bounce to exercise the debouncer.
module tb_top_fpga;
    reg clk = 1'b0;
    reg [15:0] sw4 = 16'd0, sw8 = 16'd0;
    reg [3:0]  btn = 4'd0;
    wire [15:0] led4, led8;
    wire [7:0]  s4a, s4b, an4, s8a, s8b, an8;
    wire [3:0]  sc4, sc8;
    integer checked = 0, errors = 0, run_checked = 0, cin_toggles = 0;

    localparam P = 1;   // sim dividers: debounce sample every 2^3 clocks, digit every 2^1
    top_cla4  #(.DIV_SLOW(6), .DIV_FAST(4), .DIV_DB(3), .SCAN(P)) u4 (
        .clk(clk), .sw(sw4), .btn(btn), .led(led4), .seg0(s4a), .seg1(s4b), .scope(sc4), .an(an4));
    top_simd8 #(.DIV_SLOW(6), .DIV_FAST(4), .DIV_DB(3), .SCAN(P)) u8 (
        .clk(clk), .sw(sw8), .btn(btn), .led(led8), .seg0(s8a), .seg1(s8b), .scope(sc8), .an(an8));

    always #5 clk = ~clk;
    initial begin #3000000; $display("TIMEOUT"); $finish; end

    function [3:0] unfont(input [6:0] s);   // active-low gfedcba -> hex, 4'hx if not a hex glyph
        case (~s)
            7'h3f: unfont = 4'h0; 7'h06: unfont = 4'h1; 7'h5b: unfont = 4'h2; 7'h4f: unfont = 4'h3;
            7'h66: unfont = 4'h4; 7'h6d: unfont = 4'h5; 7'h7d: unfont = 4'h6; 7'h07: unfont = 4'h7;
            7'h7f: unfont = 4'h8; 7'h6f: unfont = 4'h9; 7'h77: unfont = 4'ha; 7'h7c: unfont = 4'hb;
            7'h39: unfont = 4'hc; 7'h5e: unfont = 4'hd; 7'h79: unfont = 4'he; 7'h71: unfont = 4'hf;
            default: unfont = 4'hx;
        endcase
    endfunction

    // Watch one full scan of both displays; return the 8 decoded digits of each.
    task read_disp(output [31:0] d4, output [31:0] d8);
        integer k, n;
        begin
            d4 = 32'hxxxxxxxx; d8 = 32'hxxxxxxxx;
            repeat (8 << P) begin
                @(negedge clk);
                for (k = 0; k < 8; k = k + 1) begin
                    if (an4 == ~(8'd1 << k)) d4[k*4 +: 4] = unfont(s4a[6:0]);
                    if (an8 == ~(8'd1 << k)) d8[k*4 +: 4] = unfont(s8a[6:0]);
                end
                if (s4a !== s4b || s8a !== s8b || s4a[7] !== 1'b1 || s8a[7] !== 1'b1) begin
                    errors = errors + 1; $display("ERR seg1 != seg0 or dp lit");
                end
            end
        end
    endtask

    task press(input integer n);   // bouncy press and release, bounce shorter than the sample period
        begin
            @(negedge clk); btn[n] = 1; @(negedge clk); btn[n] = 0; @(negedge clk); btn[n] = 1;
            @(negedge clk); btn[n] = 0; @(negedge clk); btn[n] = 1;
            repeat (40) @(negedge clk);
            btn[n] = 0; @(negedge clk); btn[n] = 1; @(negedge clk); btn[n] = 0;
            repeat (40) @(negedge clk);
        end
    endtask

    // Step mode: set inputs, two step presses (capture inputs, then capture result), then check.
    task vec(input [255:0] name, input [7:0] a, input [7:0] b, input c, input m);
        reg [4:0] lo, lo4, hi;
        reg [8:0] w;
        reg [7:0] s8;
        reg cout8;
        reg [15:0] e4, e8;
        reg [31:0] d4, d8, x4, x8;
        begin
            sw4 = {8'h00, b[3:0], a[3:0]};
            sw8 = {b, a};
            if (u8.ctrl.cin  !== c) press(1);
            if (u8.ctrl.mode !== m) press(2);
            press(0); press(0);
            lo4 = a[3:0] + b[3:0] + c;
            lo  = lo4;
            hi  = a[7:4] + b[7:4];
            w   = a + b + c;
            {cout8, s8} = m ? {hi[4], hi[3:0], lo[3:0]} : w;
            e4 = {2'd0, 1'b0, 1'b0, 1'b0, c, 1'b0, lo4[4], 4'd0, lo4[3:0]};
            e8 = {2'd0, 1'b0, 1'b0, m, c, lo[4], cout8, s8};
            x4 = {4'h0, a[3:0], 4'h0, b[3:0], 3'd0, c, 3'd0, lo4[4], 4'h0, lo4[3:0]};
            x8 = {a, b, 3'd0, c, 3'd0, cout8, s8};
            read_disp(d4, d8);
            checked = checked + 1;
            $display("%0s: A=%h B=%h Cin=%b mode=%b | cla4 led=%h disp=%h | simd8 led=%h disp=%h",
                     name, a, b, c, m, led4, d4, led8, d8);
            if (led4 !== e4 || led8 !== e8 || d4 !== x4 || d8 !== x8) begin
                errors = errors + 1;
                $display("  MISMATCH expected cla4 led=%h disp=%h simd8 led=%h disp=%h", e4, x4, e8, x8);
            end
        end
    endtask

    // Run mode: at each adder-clock rising edge the registered output must equal the reference for
    // the inputs captured at the previous rising edge. Also count Cin changes between edges.
    task run_check(input integer n);
        reg [17:0] p4, p8;   // {mode, cin, sw}
        reg v, pc;
        reg [4:0] lo, hi;
        reg [8:0] w;
        reg [9:0] e8;
        begin
            v = 0;
            repeat (n) begin
                @(posedge u8.ctrl.aclk);
                #1;
                if (v) begin
                    run_checked = run_checked + 1;
                    if (u4.ctrl.aclk !== 1'b1 || {led4[8], led4[3:0]} !== p4[3:0] + p4[7:4] + p4[16]) begin
                        errors = errors + 1; $display("RUN MISMATCH cla4 led=%h", led4);
                    end
                    lo = p8[3:0] + p8[11:8] + p8[16];
                    hi = p8[7:4] + p8[15:12];
                    w  = p8[7:0] + p8[15:8] + p8[16];
                    e8 = p8[17] ? {lo[4], hi[4], hi[3:0], lo[3:0]} : {lo[4], w};
                    if ({led8[9], led8[8], led8[7:0]} !== e8 || sc8 !== {led8[8], led8[7], led8[10], 1'b1}
                        || sc4 !== {led4[8], led4[3], led4[10], 1'b1}) begin
                        errors = errors + 1; $display("RUN MISMATCH simd8 led=%h exp=%h", led8, e8);
                    end
                    if (u8.ctrl.cin !== pc) cin_toggles = cin_toggles + 1;
                end
                p4 = {1'b0, u4.ctrl.cin, sw4[15:0]};
                p8 = {u8.ctrl.mode, u8.ctrl.cin, sw8};
                pc = u8.ctrl.cin;
                v = 1;
            end
        end
    endtask

    integer i;
    initial begin
        $dumpfile("build/tb_top_fpga.vcd");
        $dumpvars(0, tb_top_fpga);
        repeat (20) @(negedge clk);
        vec("worst case Cin=0", 8'hff, 8'h00, 0, 0);
        vec("worst case Cin=1", 8'hff, 8'h00, 1, 0);
        vec("same, SIMD mode 1", 8'hff, 8'h00, 1, 1);
        vec("boundary carry mode 1", 8'h0f, 8'h01, 0, 1);
        vec("boundary carry mode 0", 8'h0f, 8'h01, 0, 0);
        for (i = 0; i < 8; i = i + 1)
            vec("generate at bit i", 8'd1 << i, 8'd1 << i, 0, 0);
        vec("all ones mode 0", 8'hff, 8'hff, 1, 0);
        vec("all ones mode 1", 8'hff, 8'hff, 1, 1);
        vec("all zero mode 1", 8'h00, 8'h00, 0, 1);
        vec("glyphs 6-9", 8'h67, 8'h89, 0, 0);
        vec("glyphs a-d", 8'hab, 8'hcd, 0, 1);
        vec("glyphs e,f", 8'hef, 8'h23, 1, 0);
        vec("mixed", 8'h5a, 8'h3c, 1, 0);
        $display("DONE step checked=%0d errors=%0d", checked, errors);

        // run modes, worst-case inputs, Cin auto-toggles
        sw4 = 16'h000f; sw8 = 16'h00ff;
        press(3);                            // rate 0 -> 1 (slow run)
        if (u8.ctrl.rate !== 2'd1) begin errors = errors + 1; $display("ERR rate"); end
        run_check(9);
        press(2);                            // SIMD mode 1
        run_check(9);
        press(3);                            // rate 2 (fast run)
        if (u8.ctrl.rate !== 2'd2) begin errors = errors + 1; $display("ERR rate"); end
        run_check(9);
        press(3);                            // back to step
        if (u8.ctrl.rate !== 2'd0) begin errors = errors + 1; $display("ERR rate"); end
        if (cin_toggles != run_checked) begin errors = errors + 1; $display("ERR Cin did not toggle every adder clock"); end
        $display("DONE run checked=%0d cin_toggles=%0d errors=%0d", run_checked, cin_toggles, errors);
        $finish;
    end
endmodule
`default_nettype wire
