`timescale 1ns/1ps

// Module that declares both interpolation_chain_top + RRC

module rrc_chain_top #(

	parameter integer RRC_NTAPS = 33,
	
	// h[0] is in RRC_COEFF[15:0]
	parameter [16*RRC_NTAPS-1:0] RRC_COEFF = {RRC_NTAPS{16'h0000}}
	
	)(
	
	input wire clk,
	
	// Processor-system reset: active low.
	input wire rst_n,
	
	// Software-controlled reset: active high.
	input wire sw_reset,
	
	input wire [12:0] bypass,
	
	input wire start,
	
	input wire signed [15:0] symbol_in,
	
	output wire [15:0] m0,
    output wire [15:0] m1,
    output wire [15:0] m2,
    output wire [15:0] m3,
	
	output wire symbol_advance,
	
	// Status.
    output wire [7:0] M,
    output wire busy,
    output wire done,
    output wire config_error,
    output wire running,

    // Debug.
    output wire [12:0] bypass_config,
    output wire [12:0] in_en,
    output wire [12:0] out_en,
    output wire [12:0] last_beat,
    output wire [7:0] main_count
	
);

	wire [15:0] z0,z1,z2,z3;
	
	// Source should present symbol_in before the rising edge on which symbol_advance is high
	wire input_advance;
	assign symbol_advance = input_advance;
	
	wire interpolation_resetn;
	assign interpolation_resetn = rst_n && !sw_reset;
	
	// Interpolation chain declaration
	interpolation_chain_top interp_chain_inst (
		.clk			(clk),
		.rst_n			(rst_n),
		.sw_reset   	(sw_reset),
		.bypass			(bypass),
		.start			(start),
		.s0				(z0),
		.s1				(z1),
		.s2				(z2),
		.s3				(z3),
		.input_advance 	(input_advance),
		.m0				(m0),
		.m1				(m1),
		.m2				(m2),
		.m3				(m3),
		.M 				(M),
		.busy			(busy),
		.done			(done),
		.config_error   (config_error),
		.running		(running),
		.bypass_config  (bypass_config),
		.in_en			(in_en),
		.out_en			(out_en),
		.last_beat      (last_beat),
		.main_count		(main_count)
	);
		
	// RRC declaration
	fir4_phase #(
		.NTAPS		(RRC_NTAPS),
		.COEFF		(RRC_COEFF)
	) rrc_inst (
		.clk		(clk),
		.resetn		(interpolation_resetn),
		.ce			(input_advance),
		
		.x0			(symbol_in),
		.x1			(16'sd0),
		.x2			(16'sd0),
		.x3			(16'sd0),
		
		.y0			(z0),
		.y1			(z1),
		.y2			(z2),
		.y3			(z3)
	);
	

endmodule
	



