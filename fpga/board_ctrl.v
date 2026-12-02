`timescale 1ns/1ps
`default_nettype none
// Board control shared by both tops (100 MHz domain).
// btn[0] step (adder clock = debounced button level), btn[1] toggle Cin, btn[2] toggle SIMD mode,
// btn[3] cycle rate: 0 = step, 1 = slow run (2^(DIV_SLOW+1) cycles), 2 = fast run (2^(DIV_FAST+1) cycles).
// In run modes Cin toggles on every falling edge of aclk, so the adder sees a Cin square wave
// that is stable at each rising (capturing) edge.
module board_ctrl #(
    parameter DIV_SLOW = 25,   // 100 MHz / 2^26 = 1.49 Hz, visible on LEDs
    parameter DIV_FAST = 16,   // 100 MHz / 2^17 = 763 Hz, for the oscilloscope
    parameter DIV_DB   = 19    // debounce sample every 2^19 cycles = 5.2 ms
) (
    input  wire       clk,
    input  wire [3:0] btn,
    output reg        aclk  = 1'b0,
    output reg        cin   = 1'b0,
    output reg        mode  = 1'b0,
    output reg  [1:0] rate  = 2'd0
);
    reg [DIV_SLOW:0] cnt = 0;
    reg [3:0] s1 = 4'd0, s2 = 4'd0, db = 4'd0, db_q = 4'd0;
    reg       cin_m = 1'b0, aclk_q = 1'b0;
    wire [3:0] press = db & ~db_q;

    always @(posedge clk) begin
        cnt <= cnt + 1'b1;
        {s2, s1} <= {s1, btn};
        if (cnt[DIV_DB-1:0] == 0) db <= s2;
        db_q <= db;
        if (press[1]) cin_m <= ~cin_m;
        if (press[2]) mode  <= ~mode;
        if (press[3]) rate  <= (rate == 2'd2) ? 2'd0 : rate + 2'd1;
        aclk   <= (rate == 2'd0) ? db[0] : (rate == 2'd1) ? cnt[DIV_SLOW] : cnt[DIV_FAST];
        aclk_q <= aclk;
        if (rate == 2'd0)        cin <= cin_m;
        else if (aclk_q & ~aclk) cin <= ~cin;
    end
endmodule
`default_nettype wire
