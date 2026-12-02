`timescale 1ns/1ps
`default_nettype none

module tb_directed;
    reg clk = 1'b0;
    reg [7:0] a = 8'h00, b = 8'h00;
    reg cin = 1'b0, simd_mode = 1'b0;
    wire [3:0] sum4;
    wire cout4;
    wire [7:0] sum8;
    wire cout8, cout0;

    reg pending = 1'b0, pending_mode;
    reg [4:0] expected_low, expected_high;
    reg [8:0] expected_wide;
    integer drive_case = 32'd0, checked_case = 32'd0;
    integer checked = 32'd0, errors = 32'd0;
    string previous_name;

    cla4_reg cla4_dut (
        .clk(clk), .a(a[3:0]), .b(b[3:0]), .cin(cin), .sum(sum4), .cout(cout4)
    );
    simd8_reg simd8_dut (
        .clk(clk), .a(a), .b(b), .cin(cin), .simd_mode(simd_mode),
        .sum(sum8), .cout(cout8), .cout0(cout0)
    );

    always #5 clk = ~clk;
    initial begin
        #1000;
        $fatal(1, "Directed testbench watchdog expired");
    end

    task automatic step(
        input string scenario,
        input [7:0] next_a,
        input [7:0] next_b,
        input next_cin,
        input next_mode
    );
        reg [8:0] expected8;
        begin
            @(negedge clk);
            drive_case = drive_case + 32'd1;
            {a, b, cin, simd_mode} = {next_a, next_b, next_cin, next_mode};
            @(posedge clk);
            #1;
            if (pending) begin
                checked = checked + 32'd1;
                checked_case = drive_case - 32'd1;
                expected8 = pending_mode
                    ? {expected_high, expected_low[3:0]}
                    : expected_wide;
                $display("case=%0d %s mode=%0b cla4 expected=%02h observed=%02h simd8 expected=%03h observed=%03h lower_cout expected=%b observed=%b",
                    checked_case, previous_name, pending_mode,
                    expected_low, {cout4, sum4}, expected8, {cout8, sum8},
                    expected_low[4], cout0);
                if ({cout4, sum4} !== expected_low ||
                    {cout8, sum8} !== expected8 || cout0 !== expected_low[4]) begin
                    errors = errors + 32'd1;
                    $error("Capture mismatch in directed case %0d", checked_case);
                end
            end
            // Current inputs launch now and must reach the following capture edge.
            expected_low = {1'b0, next_a[3:0]} + {1'b0, next_b[3:0]} + {4'b0, next_cin};
            expected_high = {1'b0, next_a[7:4]} + {1'b0, next_b[7:4]};
            expected_wide = {1'b0, next_a} + {1'b0, next_b} + {8'b0, next_cin};
            pending_mode = next_mode;
            previous_name = scenario;
            pending = 1'b1;
        end
    endtask

    integer bit_index;
    reg [7:0] onehot;
    initial begin
        $dumpfile("build/tb_directed.vcd");
        $dumpvars(0, tb_directed);
        step("all-zero wide",           8'h00, 8'h00, 1'b0, 1'b0);
        step("4-bit propagate Cin=0",  8'h0f, 8'h00, 1'b0, 1'b0);
        step("4-bit propagate Cin=1",  8'h0f, 8'h00, 1'b1, 1'b0);
        step("8-bit propagate Cin=0",  8'hff, 8'h00, 1'b0, 1'b0);
        step("8-bit propagate Cin=1",  8'hff, 8'h00, 1'b1, 1'b0);
        step("same inputs split mode", 8'hff, 8'h00, 1'b1, 1'b1);
        for (bit_index = 32'd0; bit_index < 32'd8; bit_index = bit_index + 32'd1) begin
            onehot = 8'h01 << bit_index;
            step($sformatf("generate carry at bit %0d", bit_index),
                 onehot, onehot, 1'b0, 1'b0);
        end
        step("all-one wide",           8'hff, 8'hff, 1'b1, 1'b0);
        step("all-one split",          8'hff, 8'hff, 1'b1, 1'b1);
        step("all-zero split",         8'h00, 8'h00, 1'b0, 1'b1);
        step("pipeline drain",         8'h00, 8'h00, 1'b0, 1'b0);
        $display("DONE directed checked=%0d errors=%0d", checked, errors);
        if (checked != 32'd17 || errors != 32'd0)
            $fatal(1, "Directed test failed");
        $finish;
    end
endmodule

`default_nettype wire
