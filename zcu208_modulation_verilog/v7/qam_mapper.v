`timescale 1ns / 1ps

// QAM Mapper
// Simplify by using LUTs
//
// Input:
//   symbol_in    = raw symbol from symbol_unpacker_256
//   symbol_valid = unpacker has a valid symbol
//
// Modulation mode:
//   00 = QPSK
//   01 = 16-QAM
//   10 = 64-QAM
//   11 = 256-QAM
//
// Symbol bit assignment:
//   QPSK:
//     symbol_in[0] = I bit
//     symbol_in[1] = Q bit
//
//   16-QAM:
//     symbol_in[1:0] = I bits
//     symbol_in[3:2] = Q bits
//
//   64-QAM:
//     symbol_in[2:0] = I bits
//     symbol_in[5:3] = Q bits
//
//   256-QAM:
//     symbol_in[3:0] = I bits
//     symbol_in[7:4] = Q bits
//
// Output:
//   i_out = signed 16-bit I amplitude
//   q_out = signed 16-bit Q amplitude
//

module qam_mapper (
	input wire [7:0] symbol_in,
	input wire [1:0] mod_mode,
	input wire       symbol_valid,
	
	output reg signed [15:0] i_out,
	output reg signed [15:0] q_out
);

	// 16-QAM
	function signed [15:0] map_4_levels;
		input [1:0] bits;
		begin 
			case (bits)
			
				2'b00: map_4_levels = 16'sd31920;
				2'b01: map_4_levels = 16'sd10640;
				2'b11: map_4_levels = -16'sd10640;
				2'b10: map_4_levels = -16'sd31920;
				
				default: map_4_levels = 16'sd0;
				
			endcase
		end
	endfunction

	// 64-QAM
	function signed [15:0] map_8_levels;
		input [2:0] bits;
		begin 
			case (bits)
			
				3'b000: map_8_levels = 16'sd31920;
				3'b001: map_8_levels = 16'sd22800;
				3'b011: map_8_levels = 16'sd13680;
				3'b010: map_8_levels = 16'sd4560;
				
				3'b110: map_8_levels = -16'sd4560;
				3'b111: map_8_levels = -16'sd13680;
				3'b101: map_8_levels = -16'sd22800;
				3'b100: map_8_levels = -16'sd31920;
				
				default: map_8_levels = 16'sd0;
				
			endcase
		end
	endfunction

	// 256-QAM
	function signed [15:0] map_16_levels;
		input [3:0] bits;
		begin
			case (bits)

				4'b0000: map_16_levels =  16'sd31920;
				4'b0001: map_16_levels =  16'sd27664;
				4'b0011: map_16_levels =  16'sd23408;
				4'b0010: map_16_levels =  16'sd19152;

				4'b0110: map_16_levels =  16'sd14896;
				4'b0111: map_16_levels =  16'sd10640;
				4'b0101: map_16_levels =  16'sd6384;
				4'b0100: map_16_levels =  16'sd2128;

				4'b1100: map_16_levels = -16'sd2128;
				4'b1101: map_16_levels = -16'sd6384;
				4'b1111: map_16_levels = -16'sd10640;
				4'b1110: map_16_levels = -16'sd14896;

				4'b1010: map_16_levels = -16'sd19152;
				4'b1011: map_16_levels = -16'sd23408;
				4'b1001: map_16_levels = -16'sd27664;
				4'b1000: map_16_levels = -16'sd31920;

				default: map_16_levels = 16'sd0;

			endcase
		end
	endfunction

	always @(*) begin
		i_out = 16'sd0;
		q_out = 16'sd0;
		
		if (symbol_valid) begin
			case (mod_mode)
				2'b00: begin
					i_out = symbol_in[0] ? -16'sd31920 : 16'sd31920;
					q_out = symbol_in[1] ? -16'sd31920 : 16'sd31920;
				end
				
				2'b01: begin
					i_out = map_4_levels(symbol_in[1:0]);
					q_out = map_4_levels(symbol_in[3:2]);
				end
				
				2'b10: begin
					i_out = map_8_levels(symbol_in[2:0]);
					q_out = map_8_levels(symbol_in[5:3]);
				end
				
				2'b11: begin
					i_out = map_16_levels(symbol_in[3:0]);
					q_out = map_16_levels(symbol_in[7:4]);
				end
				
				default: begin
					i_out = 16'sd0;
					q_out = 16'sd0;
				end
				
			endcase
		end
	end

endmodule
			