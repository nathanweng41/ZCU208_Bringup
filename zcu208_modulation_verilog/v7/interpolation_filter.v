`timescale 1ns / 1ps

// -----------------------------------------------------------------------------
// One four-lane interpolation stage for one real component. Instantiate one copy for I and another for Q. 
//
// Data format per lane:
//   Signed 16-bit sample
//
// bypass = 0:
//   input -> zero inserter -> FIR -> registered output mux
//
// bypass = 1:
//   input ---------------------------> registered output mux
//
// Control:
//   in_en:
//     Load the next group of four samples into the upsampler
//
//   out_en:
//     Advance the upsampler, FIR, and registered output mux. This should be shared among them (internally and externally due to the mux)
//
// During interpolation, load the first input group before the first out_en.
// For continuous operation, load the next group on the edge where:
//
//   out_en && last_beat
//
// Keep bypass fixed during a run. Reset and resynchronize the controller when
// switching modes.
//
// Coefficients:
//   Signed Q1.15, packed with h[0] in COEFF[15:0].
//
// Scaling:
//   This wrapper does NOT add interpolation gain L.
// -----------------------------------------------------------------------------

module interpolation_filter #(
	parameter integer L = 3,
	parameter integer NTAPS = 33,
	
	parameter [16*NTAPS-1:0] COEFF = {NTAPS{16'h0000}}
)(
	input wire clk,
	input wire resetn,
	
	input wire in_en,
	input wire out_en,
	input wire bypass,
	
	input wire [15:0] s0,
	input wire [15:0] s1,
	input wire [15:0] s2,
	input wire [15:0] s3,
	
    output wire [15:0] m0,
    output wire [15:0] m1,
    output wire [15:0] m2,
    output wire [15:0] m3,
	
	output wire last_beat
);
	
	wire [15:0] up0;
	wire [15:0] up1;
	wire [15:0] up2;
	wire [15:0] up3;
	
	upsampler4_phase #(
		.L		  (L),
		.SAMPLE_W (16)
	) upsampler_inst (
		.clk	  (clk),
		.resetn   (resetn),
		.in_en    (in_en),
		.out_en   (out_en),
		
		.s0       (s0),
		.s1		  (s1),
		.s2       (s2),
		.s3       (s3),
		
		.m0       (up0),
		.m1       (up1),
		.m2       (up2),
		.m3       (up3),
		
		.last_beat (last_beat)
	);
	
	// -------------------------------------------------------------------------
    // FIR for one component
    // -------------------------------------------------------------------------
	wire [15:0] filtered0;
	wire [15:0] filtered1;
	wire [15:0] filtered2;
	wire [15:0] filtered3;
	
	// Filter the upsampled samples
    fir4_phase #(
        .NTAPS (NTAPS),
        .COEFF (COEFF)
    ) fir_inst (
        .clk    (clk),
        .resetn (resetn),
        .ce     (out_en),

        .x0     (up0),
        .x1     (up1),
        .x2     (up2),
        .x3     (up3),

        .y0     (filtered0),
        .y1     (filtered1),
        .y2     (filtered2),
        .y3     (filtered3)
    );
	
	// -------------------------------------------------------------------------
    // Registered output mux
    // -------------------------------------------------------------------------

    interp_bypass_mux4 #(
        .SAMPLE_W (16)
    ) output_mux_inst (
        .clk       (clk),
        .resetn    (resetn),
        .ce        (out_en),
        .bypass    (bypass),

        .bypass0   (s0),
        .bypass1   (s1),
        .bypass2   (s2),
        .bypass3   (s3),

        .filtered0 (filtered0),
        .filtered1 (filtered1),
        .filtered2 (filtered2),
        .filtered3 (filtered3),

        .y0        (m0),
        .y1        (m1),
        .y2        (m2),
        .y3        (m3)
    );
	
endmodule