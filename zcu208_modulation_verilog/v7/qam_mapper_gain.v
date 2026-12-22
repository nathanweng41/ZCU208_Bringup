`timescale 1ns / 1ps

// 16-QAM mapper and gain control for one component: I or Q.
//
// Input: 
//	symbol_bits[1:0] = two bits for this component
//  gain_q15		 = unsigned Q1.15 gain
//
// Mapping:
//	00 -> +22000
//  01 -> +7333
//  11 -> -7333
//  10 -> -22000
//
// Gain:
//	0x0000 = 0.0
//	0x4000 = 0.5
//  0x8000 = 1.0
//  Values above 0x8000 are limited to 1.0
//
// Output:
//  symbol_out = signed 16-bit mapped and scaled value


module qam_mapper_gain (

	input wire [1:0] symbol_bits,
	input wire [15:0] gain_q15,
	
	output wire signed [15:0] symbol_out
);

	localparam signed [15:0] MAX_AMPLITUDE = 16'sd22000;
	localparam signed [15:0] INNER_AMPLITUDE = 16'sd7333;
	
	localparam signed [32:0] ROUND_POS = 33'sd16384; // 2^14
	localparam signed [32:0] ROUND_NEG = 33'sd16383; // 2^14 - 1
	
	reg signed [15:0] mapped_symbol;
	
	wire [15:0] gain_limited;
	wire signed [16:0] gain_signed;
	wire signed [32:0] product;
	wire signed [32:0] rounded_wide;
	
	always @(*) begin
		case (symbol_bits)
			2'b00: mapped_symbol = MAX_AMPLITUDE;
			2'b01: mapped_symbol = INNER_AMPLITUDE;
			2'b11: mapped_symbol = -INNER_AMPLITUDE;
			2'b10: mapped_symbol = -MAX_AMPLITUDE;
			default: mapped_symbol = 16'sd0;
		endcase
	end
	
	assign gain_limited = (gain_q15 > 16'h8000) ? 16'h8000 : gain_q15;
	
	assign gain_signed = $signed({1'b0, gain_limited});
	assign product = mapped_symbol * gain_signed;
	
	// Round to nearest; ties are rounded away from zero
	assign rounded_wide = (product >= 0) ? ((product + ROUND_POS) >>> 15) : ((product + ROUND_NEG) >>> 15);
	
	assign symbol_out = rounded_wide[15:0];
	
endmodule
	
	
	

