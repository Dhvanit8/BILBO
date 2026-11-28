//============================================================================
// bilbo_register.v  --  N-bit BILBO register (Fig 15.24 - 15.29)
//
//   B1 B2 | mode
//   ------+------------------------------------------------
//    0  0 | serial scan      Q1<=SI,  Qi<=Q(i-1)          SO = Qn
//    0  1 | LFSR (pattern generator)   Q1<=feedback, Qi<=Q(i-1)
//    1  0 | normal D flip-flop         Qi<=Di
//    1  1 | MISR (signature analyser)   Q1<=D1^feedback, Qi<=Di^Q(i-1)
//
// FEEDBACK / POLYNOMIAL
//   feedback = XOR of the Q bits selected by TAPS  (TAPS[0] = Q1 ... TAPS[N-1] = Qn)
//   For a primitive polynomial  x^N + x^e1 + x^e2 + ... + 1  (your professor's
//   table lists only e1, e2, ..., 0), tap Q(N-e) for every listed exponent e:
//        exponent 0  -> Qn   (always a tap)
//        exponent e  -> Q(N-e)
//
//   N=4 : x^4+x+1        table "1 0"        -> Q3,Q4        -> TAPS = 4'b1100
//   N=8 : x^8+x^6+x^5+x+1 table "6 5 1 0"   -> Q2,Q3,Q7,Q8  -> TAPS = 8'b1100_0110
//   N=12: x^12+x^7+x^4+x^3+1 "7 4 3 0"      -> Q5,Q8,Q9,Q12 -> TAPS = 12'h990
//   N=16: x^16+x^5+x^3+x^2+1 "5 3 2 0"      -> Q11,Q13,Q14,Q16 -> TAPS = 16'hB400
//
// NOTE: an LFSR locks up in the all-zero state -> scan in a non-zero seed
//       (B1B2=00) before switching to LFSR mode.
//============================================================================
`timescale 1ns/1ps

module bilbo_register #(
    parameter N            = 4,
    parameter [N-1:0] TAPS = 4'b1100        // x^4 + x + 1
)(
    input  wire         clk,
    input  wire         rst_n,
    input  wire         b1,
    input  wire         b2,
    input  wire         si,        // serial scan input
    input  wire [N-1:0] d,         // parallel inputs  D1..Dn  (d[0] = D1)
    output wire [N-1:0] q,         // parallel outputs Q1..Qn  (q[0] = Q1)
    output wire         so         // serial scan output (= Qn)
);

    // Shared control: OR( NOT(B1), B2 )  -> 0 only in normal-DFF mode
    wire shift_en = ~b1 | b2;

    // LFSR / MISR feedback: XOR of selected taps
    wire fb = ^(q & TAPS);

    // MUX in front of cell 1:  B2=0 -> SI (scan),  B2=1 -> feedback
    wire first_in = b2 ? fb : si;

    genvar i;
    generate
        for (i = 0; i < N; i = i + 1) begin : g_cell
            bilbo_cell u_cell (
                .clk      (clk),
                .rst_n    (rst_n),
                .b1       (b1),
                .shift_en (shift_en),
                .d        (d[i]),
                .prev     ((i == 0) ? first_in : q[(i == 0) ? 0 : i-1]),
                .q        (q[i])
            );
        end
    endgenerate

    assign so = q[N-1];

endmodule