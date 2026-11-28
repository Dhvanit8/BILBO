// bilbo_top.v  --  Complete self-test architecture (

//   start -> SEED -> RUN -> UNLOAD -> done.  'pass' compares sig to golden_sig.

`timescale 1ns/1ps

module bilbo_top #(
    parameter N            = 4,
    parameter [N-1:0] TAPS = 4'b1100,       // x^4 + x + 1
    parameter TEST_LEN     = 15,            // 15 patterns
    parameter [N-1:0] SEED = 4'b0001
)(
    input  wire         clk,
    input  wire         rst_n,
    input  wire         start,
    input  wire         fault_en,           // inject fault into CUT
    input  wire [N-1:0] golden_sig,         // expected fault-free signature

    output wire         busy,
    output wire         done,
    output wire [N-1:0] sig,
    output wire         pass,
    output wire [N-1:0] q1_dbg,             // generator state (debug)
    output wire [N-1:0] q2_dbg              // MISR state      (debug)
);

    wire b1_a, b2_a, b1_b, b2_b, si_a, si_b, so2, so1;
    wire [N-1:0] q1, q2, cut_out;

    bilbo_controller #(.N(N), .TEST_LEN(TEST_LEN), .SEED(SEED)) u_ctrl (
        .clk(clk), .rst_n(rst_n), .start(start), .so2(so2),
        .b1_a(b1_a), .b2_a(b2_a), .b1_b(b1_b), .b2_b(b2_b),
        .si_a(si_a), .si_b(si_b),
        .sig(sig), .busy(busy), .done(done)
    );

    // BILBO1: pattern generator, drives CUT
    bilbo_register #(.N(N), .TAPS(TAPS)) u_bilbo1 (
        .clk(clk), .rst_n(rst_n), .b1(b1_a), .b2(b2_a),
        .si(si_a), .d({N{1'b0}}), .q(q1), .so(so1)
    );

    // CUT between the two BILBOs
    cut u_cut (.x(q1), .fault_en(fault_en), .y(cut_out));

    // BILBO2: response compactor, observes CUT
    bilbo_register #(.N(N), .TAPS(TAPS)) u_bilbo2 (
        .clk(clk), .rst_n(rst_n), .b1(b1_b), .b2(b2_b),
        .si(si_b), .d(cut_out), .q(q2), .so(so2)
    );

    assign pass   = done & (sig == golden_sig);
    assign q1_dbg = q1;
    assign q2_dbg = q2;

endmodule