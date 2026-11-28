//============================================================================
// bilbo_cell.v  --  ONE bit of the BILBO register (Bushnell/Agrawal Fig 15.24)
//
//   D-FF  +  NAND (parallel-data gate)  +  NAND (shift/feedback gate)  +  XOR
//
//        d    --\
//        b1   ---NAND--(n1)--\
//                             XOR --> D-FF --> q
//        prev ---\            /
//        shift_en-NAND--(n2)-/
//
//   ff_d = n1 ^ n2 = ~(d & b1) ^ ~(shift_en & prev) = (d & b1) ^ (shift_en & prev)
//   (the two inversions cancel inside the XOR; the book uses NANDs only
//    because they are faster than AND/OR gates)
//
//   shift_en = ~B1 | B2   (shared by every cell, generated in bilbo_register)
//
//   B1 B2 | shift_en | ff_d                | mode
//   ------+----------+---------------------+---------------------------
//    0  0 |    1     | prev                | serial scan
//    0  1 |    1     | prev                | LFSR   (d blocked by b1=0)
//    1  0 |    0     | d                   | normal D flip-flop
//    1  1 |    1     | d ^ prev            | MISR
//============================================================================
`timescale 1ns/1ps

module bilbo_cell (
    input  wire clk,
    input  wire rst_n,      // async active-low reset (for simulation / FPGA init)
    input  wire b1,         // gates the parallel data input
    input  wire shift_en,   // enables the previous-stage / feedback path
    input  wire d,          // parallel data input  (Di)
    input  wire prev,       // Q of previous cell (or MUX output for cell 1)
    output reg  q           // flip-flop output     (Qi)
);

    wire n1   = ~(d & b1);            // NAND on the parallel-data path
    wire n2   = ~(shift_en & prev);   // NAND on the shift/feedback path
    wire ff_d = n1 ^ n2;              // XOR merges both paths

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) q <= 1'b0;
        else        q <= ff_d;
    end

endmodule