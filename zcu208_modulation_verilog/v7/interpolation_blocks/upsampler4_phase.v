`timescale 1ns / 1ps

module upsampler4_phase #(
    parameter integer L        = 3,
    parameter integer SAMPLE_W = 16
)(
    input  wire clk,
    input  wire resetn,
	
	// Controlled by the external scheduler
	input wire in_en,
	input wire out_en,

    // Input: four consecutive samples
    input  wire [SAMPLE_W-1:0] s0,
    input  wire [SAMPLE_W-1:0] s1,
    input  wire [SAMPLE_W-1:0] s2,
    input  wire [SAMPLE_W-1:0] s3,

    // Output: four consecutive zero-inserted samples
    output wire [SAMPLE_W-1:0] m0,
    output wire [SAMPLE_W-1:0] m1,
    output wire [SAMPLE_W-1:0] m2,
    output wire [SAMPLE_W-1:0] m3,

	// Optional, may use this to debug
	output wire last_beat
);

    // Avoid a zero-width counter for L = 1.
    localparam integer COUNT_W = (L <= 1) ? 1 : $clog2(L);

    // Store one input beat.
    reg [SAMPLE_W-1:0] sample0;
    reg [SAMPLE_W-1:0] sample1;
    reg [SAMPLE_W-1:0] sample2;
    reg [SAMPLE_W-1:0] sample3;

    // Index of the output beat generated from the stored input beat.
    //
    // For L = 3:
    //   beat_index = 0, 1, 2
    reg [COUNT_W-1:0] beat_index;
	
	assign last_beat = (beat_index == L-1);

    always @(posedge clk) begin
        if (!resetn) begin
            sample0    <= {SAMPLE_W{1'b0}};
            sample1    <= {SAMPLE_W{1'b0}};
            sample2    <= {SAMPLE_W{1'b0}};
            sample3    <= {SAMPLE_W{1'b0}};
        end else if (in_en) begin
			// Store a new group of four samples.
			sample0    <= s0;
			sample1    <= s1;
			sample2    <= s2;
			sample3    <= s3;
		end
	end
       
	// Advance through the L output beats
	
	always @(posedge clk) begin
		if (!resetn) begin
			beat_index <= {COUNT_W{1'b0}};
		end else if (out_en) begin
			if (last_beat)
				beat_index <= {COUNT_W{1'b0}};
			else
				beat_index <= beat_index + 1;
		end
	end
				
    // -------------------------------------------------------------------------
    // Select the sample or zero for one output lane.
	//
    // Position in the expanded sequence: 
    // 
    // 		position = 4 * beat_index + output_lane
    // 
    // Stored samples appear at positions 0, L, 2L, and 3L. 
    // -------------------------------------------------------------------------

    function [SAMPLE_W-1:0] select_output_sample;

        input [COUNT_W-1:0] beat;
        input integer output_lane;

        input [SAMPLE_W-1:0] a;
		input [SAMPLE_W-1:0] b;
		input [SAMPLE_W-1:0] c;
		input [SAMPLE_W-1:0] d;
		
		integer position;

        begin
			// Detect if position is multiple of L. If it is, it's a valid sample and not zero.
            position = 4*beat + output_lane;

            if (position == 0)
                select_output_sample = a;
            else if (position == L)
                select_output_sample = b;
            else if (position == 2*L)
                select_output_sample = c;
            else if (position == 3*L)
                select_output_sample = d;
            else
                select_output_sample = {SAMPLE_W{1'b0}};
        end

    endfunction

    assign m0 = select_output_sample(beat_index, 0, sample0, sample1, sample2, sample3);
    assign m1 = select_output_sample(beat_index, 1, sample0, sample1, sample2, sample3);
    assign m2 = select_output_sample(beat_index, 2, sample0, sample1, sample2, sample3);
    assign m3 = select_output_sample(beat_index, 3, sample0, sample1, sample2, sample3);

endmodule