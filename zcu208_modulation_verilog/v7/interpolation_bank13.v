`timescale 1ns/1ps

// 13-stage interpolation bank for one real component
// Instantiate one bank for I and another for Q
//
// Four consecutive 16-bit samples per beat:
// 	s0 / m0 = earliest sample
//  s3 / m3 = latest sample
//
// Control:
// 	in_en[i]     = input enable for stage i
//  out_en[i]    = output enable for stage i
//  bypass[i]    = 1: bypass the interpolation stage
//                 0: use the interpolation stage
//  last_beat[i] = final upsampler beat for stage i
// External scheduler controls each stage's input/output enables and bypass.

module interpolation_bank13 (
    input wire clk, 
	input wire resetn,
    input wire [12:0] in_en, 
	input wire [12:0] out_en,
    input wire [12:0] bypass,
    input wire [15:0] s0, s1, s2, s3,
    output wire [15:0] m0, m1, m2, m3,
    output wire [12:0] last_beat
);
    `include "interp_bank_coeffs.vh"
    wire [15:0] lane0 [0:13];
    wire [15:0] lane1 [0:13];
    wire [15:0] lane2 [0:13];
    wire [15:0] lane3 [0:13];
    assign lane0[0] = s0; 
	assign lane1[0] = s1;
    assign lane2[0] = s2; 
	assign lane3[0] = s3;
	
	// Index [0] maps to 2x interpolation
    interpolation_filter #(
		.L(2), 
		.NTAPS(NTAPS_2), 
		.COEFF(COEFF_2)
	) stage_2x (
		.clk(clk), 
		.resetn(resetn), 
		.in_en(in_en[0]),
        .out_en(out_en[0]), 
		.bypass(bypass[0]),
        .s0(lane0[0]), 
		.s1(lane1[0]), 
		.s2(lane2[0]), 
		.s3(lane3[0]),
        .m0(lane0[1]), 
		.m1(lane1[1]), 
		.m2(lane2[1]), 
		.m3(lane3[1]),
        .last_beat(last_beat[0])
    );
	
	// Index [1] maps to 3x interpolation
    interpolation_filter #(
		.L(3), 
		.NTAPS(NTAPS_3), 
		.COEFF(COEFF_3)
	) stage_3x (
        .clk(clk), 
		.resetn(resetn), 
		.in_en(in_en[1]),
        .out_en(out_en[1]), 
		.bypass(bypass[1]),
        .s0(lane0[1]), 
		.s1(lane1[1]), 
		.s2(lane2[1]), 
		.s3(lane3[1]),
        .m0(lane0[2]), 
		.m1(lane1[2]), 
		.m2(lane2[2]), 
		.m3(lane3[2]),
        .last_beat(last_beat[1])
    );
	
	// Index [2] maps to 4x interpolation
    interpolation_filter #(
		.L(4), 
		.NTAPS(NTAPS_4), 
		.COEFF(COEFF_4)
	) stage_4x (
        .clk(clk), 
		.resetn(resetn), 
		.in_en(in_en[2]),
        .out_en(out_en[2]), 
		.bypass(bypass[2]),
        .s0(lane0[2]), 
		.s1(lane1[2]), 
		.s2(lane2[2]), 
		.s3(lane3[2]),
        .m0(lane0[3]), 
		.m1(lane1[3]), 
		.m2(lane2[3]), 
		.m3(lane3[3]),
        .last_beat(last_beat[2])
    );
	
	// Index [3] maps to 5x interpolation
    interpolation_filter #(
		.L(5), 
		.NTAPS(NTAPS_5), 
		.COEFF(COEFF_5)
	) stage_5x (
        .clk(clk), 
		.resetn(resetn), 
		.in_en(in_en[3]),
        .out_en(out_en[3]), 
		.bypass(bypass[3]),
        .s0(lane0[3]), 
		.s1(lane1[3]), 
		.s2(lane2[3]), 
		.s3(lane3[3]),
        .m0(lane0[4]), 
		.m1(lane1[4]), 
		.m2(lane2[4]), 
		.m3(lane3[4]),
        .last_beat(last_beat[3])
    );
	
	// Index [4] maps to 7x interpolation
    interpolation_filter #(
		.L(7), 
		.NTAPS(NTAPS_7), 
		.COEFF(COEFF_7)
	) stage_7x (
        .clk(clk), 
		.resetn(resetn), 
		.in_en(in_en[4]),
        .out_en(out_en[4]), 
		.bypass(bypass[4]),
        .s0(lane0[4]), 
		.s1(lane1[4]), 
		.s2(lane2[4]), 
		.s3(lane3[4]),
        .m0(lane0[5]), 
		.m1(lane1[5]), 
		.m2(lane2[5]), 
		.m3(lane3[5]),
        .last_beat(last_beat[4])
    );
	
	// Index [5] maps to 9x interpolation
    interpolation_filter #(
		.L(9), 
		.NTAPS(NTAPS_9), 
		.COEFF(COEFF_9)
	) stage_9x (
        .clk(clk), 
		.resetn(resetn),
		.in_en(in_en[5]),
        .out_en(out_en[5]),
		.bypass(bypass[5]),
        .s0(lane0[5]),
		.s1(lane1[5]),
		.s2(lane2[5]),
		.s3(lane3[5]),
        .m0(lane0[6]),
		.m1(lane1[6]),
		.m2(lane2[6]),
		.m3(lane3[6]),
        .last_beat(last_beat[5])
    );
	
	// Index [6] maps to 11x interpolation
    interpolation_filter #(
		.L(11), 
		.NTAPS(NTAPS_11), 
		.COEFF(COEFF_11)
	) stage_11x (
        .clk(clk), 
		.resetn(resetn),
		.in_en(in_en[6]),
        .out_en(out_en[6]),
		.bypass(bypass[6]),
        .s0(lane0[6]),
		.s1(lane1[6]),
		.s2(lane2[6]),
		.s3(lane3[6]),
        .m0(lane0[7]),
		.m1(lane1[7]),
		.m2(lane2[7]),
		.m3(lane3[7]),
        .last_beat(last_beat[6])
    );
	
	// Index [7] maps to 13x interpolation
    interpolation_filter #(
		.L(13),
		.NTAPS(NTAPS_13),
		.COEFF(COEFF_13)
	) stage_13x (
        .clk(clk), 
		.resetn(resetn),
		.in_en(in_en[7]),
        .out_en(out_en[7]),
		.bypass(bypass[7]),
        .s0(lane0[7]),
		.s1(lane1[7]),
		.s2(lane2[7]),
		.s3(lane3[7]),
        .m0(lane0[8]),
		.m1(lane1[8]),
		.m2(lane2[8]),
		.m3(lane3[8]),
        .last_beat(last_beat[7])
    );
	
	// Index [8] maps to 16x interpolation
    interpolation_filter #(
		.L(16),
		.NTAPS(NTAPS_16),
		.COEFF(COEFF_16)
	) stage_16x (
        .clk(clk),
		.resetn(resetn),
		.in_en(in_en[8]),
        .out_en(out_en[8]),
		.bypass(bypass[8]),
        .s0(lane0[8]),
		.s1(lane1[8]),
		.s2(lane2[8]),
		.s3(lane3[8]),
        .m0(lane0[9]),
		.m1(lane1[9]),
		.m2(lane2[9]),
		.m3(lane3[9]),
        .last_beat(last_beat[8])
    );
	
	// Index [9] maps to 17x interpolation
    interpolation_filter #(
		.L(17),
		.NTAPS(NTAPS_17),
		.COEFF(COEFF_17)
	) stage_17x (
		.clk(clk),
		.resetn(resetn),
		.in_en(in_en[9]),
        .out_en(out_en[9]),
		.bypass(bypass[9]),
        .s0(lane0[9]),
		.s1(lane1[9]),
		.s2(lane2[9]),
		.s3(lane3[9]),
        .m0(lane0[10]),
		.m1(lane1[10]),
		.m2(lane2[10]),
		.m3(lane3[10]),
        .last_beat(last_beat[9])
    );
	
	// Index [10] maps to 19x interpolation
    interpolation_filter #(
		.L(19),
		.NTAPS(NTAPS_19),
		.COEFF(COEFF_19)
	) stage_19x (
        .clk(clk),
		.resetn(resetn),
		.in_en(in_en[10]),
        .out_en(out_en[10]), 
		.bypass(bypass[10]),
        .s0(lane0[10]),
		.s1(lane1[10]),
		.s2(lane2[10]),
		.s3(lane3[10]),
        .m0(lane0[11]),
		.m1(lane1[11]),
		.m2(lane2[11]),
		.m3(lane3[11]),
        .last_beat(last_beat[10])
    );
	
	// Index [11] maps to 23x interpolation
    interpolation_filter #(
		.L(23),
		.NTAPS(NTAPS_23),
		.COEFF(COEFF_23)
	) stage_23x (
        .clk(clk),
		.resetn(resetn),
		.in_en(in_en[11]),
        .out_en(out_en[11]),
		.bypass(bypass[11]),
        .s0(lane0[11]),
		.s1(lane1[11]),
		.s2(lane2[11]),
		.s3(lane3[11]),
        .m0(lane0[12]),
		.m1(lane1[12]),
		.m2(lane2[12]),
		.m3(lane3[12]),
        .last_beat(last_beat[11])
    );
	
	// Index [12] maps to 25x interpolation
    interpolation_filter #(
		.L(25),
		.NTAPS(NTAPS_25),
		.COEFF(COEFF_25)
	) stage_25x (
        .clk(clk),
		.resetn(resetn),
		.in_en(in_en[12]),
        .out_en(out_en[12]),
		.bypass(bypass[12]),
        .s0(lane0[12]),
		.s1(lane1[12]),
		.s2(lane2[12]),
		.s3(lane3[12]),
        .m0(lane0[13]),
		.m1(lane1[13]),
		.m2(lane2[13]),
		.m3(lane3[13]),
        .last_beat(last_beat[12])
    );
	
    assign m0 = lane0[13]; 
	assign m1 = lane1[13];
    assign m2 = lane2[13]; 
	assign m3 = lane3[13];
	
endmodule
