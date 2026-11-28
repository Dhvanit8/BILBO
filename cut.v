//============================================================================
// cut.v  --  Circuit Under Test (4-input / 4-output combinational block)
//
//   fault_en = 1 injects a  stuck-at-1  fault on internal node n_ad
//   (the AND gate a&d), so you can see the signature change.
//============================================================================
`timescale 1ns/1ps

module cut (
    input  wire [3:0] x,
    input  wire       fault_en,     // 0 = fault-free, 1 = n_ad stuck-at-1
    output wire [3:0] y
);

    wire a = x[0], b = x[1], c = x[2], d = x[3];

    wire n_ad = (a & d) | fault_en;       // internal node (fault site)

    assign y[0] = a ^ b;
    assign y[1] = (b & c) | d;
    assign y[2] = ~n_ad ^ c;
    assign y[3] = (a | b) & (c ^ d);

endmodule