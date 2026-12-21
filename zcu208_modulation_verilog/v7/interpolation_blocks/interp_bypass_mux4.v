`timescale 1ns / 1ps

// -----------------------------------------------------------------------------
// Registered four-lane interpolation-stage bypass mux
//
// bypass = 0: select upsampler + FIR output
// bypass = 1: select original input samples
//
// Lane 0 is the earliest sample.
//
// On each rising edge with ce = 1, the selected input is captured.
// When ce = 0, the output registers hold their previous values.
// Reset is synchronous and active-low.
// -----------------------------------------------------------------------------

module interp_bypass_mux4 #(
	parameter integer SAMPLE_W = 16
) (
	input wire clk,
	input wire resetn,
	input wire ce,
	
	input wire bypass,
	
	// Original input samples
	input wire [SAMPLE_W-1:0] bypass0,
	input wire [SAMPLE_W-1:0] bypass1,
	input wire [SAMPLE_W-1:0] bypass2,
	input wire [SAMPLE_W-1:0] bypass3,
	
	// Output of the upsampler + FIR.
    input wire [SAMPLE_W-1:0] filtered0,
    input wire [SAMPLE_W-1:0] filtered1,
    input wire [SAMPLE_W-1:0] filtered2,
    input wire [SAMPLE_W-1:0] filtered3,
	
    // Registered output.
    output reg [SAMPLE_W-1:0] y0,
    output reg [SAMPLE_W-1:0] y1,
    output reg [SAMPLE_W-1:0] y2,
    output reg [SAMPLE_W-1:0] y3
);
	
	always @(posedge clk) begin
		if (!resetn) begin
			y0 <= {SAMPLE_W{1'b0}};
			y1 <= {SAMPLE_W{1'b0}};
			y2 <= {SAMPLE_W{1'b0}};
			y3 <= {SAMPLE_W{1'b0}};
		end else if (ce) begin
			if (bypass) begin
				y0 <= bypass0;
				y1 <= bypass1;
				y2 <= bypass2;
				y3 <= bypass3;
			end else begin
				y0 <= filtered0;
				y1 <= filtered1;
				y2 <= filtered2;
				y3 <= filtered3;
			end
		end
	end
	
endmodule