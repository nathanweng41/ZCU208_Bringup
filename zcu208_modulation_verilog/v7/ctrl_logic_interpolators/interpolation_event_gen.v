`timescale 1ns / 1ps

//
// Programmable enable event generator
// Top level should initiate 13 pairs of event generators (one pair (in_en, out_en) per stage)
// 
// Assumptions:
// 		Period >= 1, period divides M exactly, init is asserted before FSM enters FSM_RUN, period and M remain stable while run is high.
//
//
// Example: M = 15, period = 5
//
// 		Initial next_event = 4
//		Events occur at count = 4, 9, 14, then repeat. 
//

module interpolation_event_gen (
	input wire clk,
	input wire rst_n,
	
	input wire init,
	
	input wire FSM_RUN,
	input wire [7:0] M,
	input wire [7:0] period,
	input wire [7:0] main_count, // main count from interpolation_main_counter.v
	
	output wire event_en
);

	reg [7:0] next_event; // Main-counter value at which this event should occur
	
	assign event_en = FSM_RUN && (main_count == next_event);
	
	always @(posedge clk) begin
		if (!rst_n) begin
			next_event <= 8'd0;
			
		end else if (init) begin
			// First event occurs after "period" counter positions: 
			// period = 1 -> count 0
			// period = 5 -> count 4
			next_event <= period - 8'd1;
		
		end else if (event_en) begin
			if (next_event == M - 8'd1) begin
				// last event before the main counter wraps. 
				next_event <= period - 8'd1;
			end else begin
				next_event <= next_event + period;
			end
		end
	end
endmodule
