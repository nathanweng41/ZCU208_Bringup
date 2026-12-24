`timescale 1ns / 1ps

// -----------------------------------------------------------------------------
// Gain control for one component: I or Q.
//
// Input:
//   sample_in = signed 16-bit sample
//
// Gain:
//   gain_q15 = unsigned gain with 15 fractional bits
//
//   0x0000 = 0.0
//   0x4000 = 0.5
//   0x8000 = 1.0
//
//   Values above 0x8000 are limited to 1.0.
//
// Output:
//   sample_out = signed 16-bit scaled sample
//
// This block is combinational. The downstream RRC samples sample_out on the
// rising edge where symbol_advance is asserted.
// -----------------------------------------------------------------------------

module pregain_ctrl (

    input wire signed [15:0] sample_in,
    input wire        [15:0] gain_q15,

    output wire signed [15:0] sample_out

);

    localparam signed [32:0] ROUND_POS = 33'sd16384; // 2^14
    localparam signed [32:0] ROUND_NEG = 33'sd16383; // 2^14 - 1

    // Limit gain to 1.0.
    wire [15:0] gain_limited;

    // Extend gain to 17 bits so 0x8000 represents +32768.
    wire signed [16:0] gain_signed;

    // Signed 16-bit sample × signed 17-bit gain.
    wire signed [32:0] product;

    wire signed [32:0] rounded_wide;

    assign gain_limited = (gain_q15 > 16'h8000) ? 16'h8000 : gain_q15;

    assign gain_signed = $signed({1'b0, gain_limited});

    assign product = sample_in * gain_signed;

    // Round to nearest; halfway cases round away from zero.
    assign rounded_wide = (product >= 0) ? ((product + ROUND_POS) >>> 15) : ((product + ROUND_NEG) >>> 15);

    assign sample_out = rounded_wide[15:0];

endmodule