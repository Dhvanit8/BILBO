//============================================================================
// bilbo_controller.v  --  (optional) test sequencer for the Fig 15.25 setup
//
//   BILBO1 = pattern generator (LFSR)  ->  CUT  ->  BILBO2 = MISR
//
//   IDLE   : both BILBOs in normal mode, wait for start
//   SEED   : N cycles, both in scan mode (00).  SEED is shifted into BILBO1,
//            zeros into BILBO2  (non-zero LFSR seed, zero MISR seed)
//   RUN    : TEST_LEN cycles.  BILBO1 = LFSR (01), BILBO2 = MISR (11)
//   UNLOAD : N cycles, BILBO2 in scan mode, signature shifted out on so2
//            (MSB = Qn first) and collected into 'sig'
//   DONE   : sig valid, 'done' high until start is released
//============================================================================
`timescale 1ns/1ps

module bilbo_controller #(
    parameter N        = 4,
    parameter TEST_LEN = 15,                          // number of test clocks
    parameter [N-1:0] SEED = {{(N-1){1'b0}}, 1'b1}    // LFSR seed (non-zero!)
)(
    input  wire         clk,
    input  wire         rst_n,
    input  wire         start,
    input  wire         so2,        // serial out of BILBO2 (signature)

    // mode controls for BILBO1 (generator) and BILBO2 (analyser)
    output reg          b1_a,
    output reg          b2_a,
    output reg          b1_b,
    output reg          b2_b,
    output wire         si_a,       // serial seed into BILBO1
    output wire         si_b,       // serial input of BILBO2 (zeros)

    output reg [N-1:0]  sig,        // collected signature
    output wire         busy,
    output wire         done
);

    localparam [2:0] S_IDLE   = 3'd0,
                     S_SEED   = 3'd1,
                     S_RUN    = 3'd2,
                     S_UNLOAD = 3'd3,
                     S_DONE   = 3'd4;

    reg [2:0]  state;
    reg [15:0] cnt;

    assign busy = (state != S_IDLE) && (state != S_DONE);
    assign done = (state == S_DONE);

    // seed bit stream: MSB first so that after N shifts Q[i] = SEED[i]
    wire [N-1:0] seed_sh = SEED >> (N - 1 - cnt);
    assign si_a = (state == S_SEED) ? seed_sh[0] : 1'b0;
    assign si_b = 1'b0;

    // ---------------- state / counter ----------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            cnt   <= 16'd0;
            sig   <= {N{1'b0}};
        end else begin
            case (state)
                S_IDLE: begin
                    cnt <= 16'd0;
                    if (start) begin
                        sig   <= {N{1'b0}};
                        state <= S_SEED;
                    end
                end

                S_SEED: begin
                    if (cnt == N-1) begin cnt <= 16'd0; state <= S_RUN; end
                    else            cnt <= cnt + 16'd1;
                end

                S_RUN: begin
                    if (cnt == TEST_LEN-1) begin cnt <= 16'd0; state <= S_UNLOAD; end
                    else                   cnt <= cnt + 16'd1;
                end

                S_UNLOAD: begin
                    sig <= {sig[N-2:0], so2};         // MSB first
                    if (cnt == N-1) begin cnt <= 16'd0; state <= S_DONE; end
                    else            cnt <= cnt + 16'd1;
                end

                S_DONE: begin
                    if (!start) state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

    // ---------------- mode outputs (Moore) ----------------
    always @(*) begin
        // default: normal D-FF mode (1,0)
        b1_a = 1'b1; b2_a = 1'b0;
        b1_b = 1'b1; b2_b = 1'b0;
        case (state)
            S_SEED:   begin b1_a = 1'b0; b2_a = 1'b0;     // scan
                            b1_b = 1'b0; b2_b = 1'b0; end
            S_RUN:    begin b1_a = 1'b0; b2_a = 1'b1;     // LFSR
                            b1_b = 1'b1; b2_b = 1'b1; end // MISR
            S_UNLOAD: begin b1_a = 1'b0; b2_a = 1'b0;     // scan
                            b1_b = 1'b0; b2_b = 1'b0; end
            default: ;
        endcase
    end

endmodule