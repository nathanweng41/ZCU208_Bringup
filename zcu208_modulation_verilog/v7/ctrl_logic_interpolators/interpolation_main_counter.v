`timescale 1ns / 1ps

// Main scheduler counter
// Counts from 0 to M-1, then wraps back to 0.
// M must be greater than or equal to 1 and stable while run is high

// When run is low, count is held at 0. The first cycle of RUN therefore begins with count = 0.

module interpolation_main_counter (
	input wire clk,
	input wire rst_n, 
	
	input wire FSM_RUN,
	input wire [7:0] M,
	
	output reg [7:0] count
);

	always @(posedge clk) begin
		if (!rst_n) begin
			count <= 8'd0;
		end else if (!FSM_RUN) begin
			count <= 8'd0;
		end else if (count == M-8'd1) begin
			count <= 8'd0;
		end else begin
			count <= count + 8'd1;
		end
	end
endmodule

			