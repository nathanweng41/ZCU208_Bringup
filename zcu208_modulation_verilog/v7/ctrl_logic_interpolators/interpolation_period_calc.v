`timescale 1ns/1ps

// Scheduler code draft

module interpolation_period_calc (	
	input wire clk,
	input wire rst_n,
	input wire [12:0] bypass, // 1 = bypass, 0 = interpolate
    input wire FSM_START, // Pulse high to start a calculation
	//input wire last_beat,
	output reg [12:0] bypass_config, // Capture bypass config so it can't change halfway
    output reg [7:0] M,
	output wire [103:0] out_period_flat,
	output wire [103:0] in_period_flat,
	// Status
	output reg busy,
	output reg done,
	output reg config_error
);

	reg [7:0] out_period [0:12];
	reg [7:0] in_period [0:12];
	
	reg [7:0] D; // Holds running product
	reg [3:0] idx; // Tracks which bit (0 to 12) we are one
	
	function [7:0] stage_factor;
		input [3:0] stage_idx;
		
		begin 
			case (stage_idx)	
				4'd0:	stage_factor = 8'd2;
				4'd1: 	stage_factor = 8'd3;
				4'd2:	stage_factor = 8'd4;
				4'd3: 	stage_factor = 8'd5;
				4'd4:	stage_factor = 8'd7;
				4'd5: 	stage_factor = 8'd9;
				4'd6:	stage_factor = 8'd11;
				4'd7: 	stage_factor = 8'd13;
				4'd8:	stage_factor = 8'd16;
				4'd9: 	stage_factor = 8'd17;
				4'd10:	stage_factor = 8'd19;
				4'd11:  stage_factor = 8'd23;
				4'd12: 	stage_factor = 8'd25;
				default: stage_factor = 8'd1;
			endcase
		end
	endfunction 
	
	
    wire [7:0] current_factor;
	
	assign current_factor = stage_factor(idx);
	
	// Calculate input period of current stage
	wire [15:0] in_period_product;
	wire [15:0] in_period_next_D;
	
	// Use a wider result so the product can be checked before narrowing to 8-bits. 
	assign in_period_product = {8'd0, D} * {8'd0, current_factor};
	
	assign in_period_next_D = bypass_config[idx] ? {8'd0, D} : in_period_product;
	
	integer i;
	
	always @(posedge clk) begin
		if (!rst_n) begin
		
			bypass_config <= 13'h1FFF;
			M 			  <= 8'd1;
		
			for (i = 0; i < 13; i = i + 1) begin
				out_period[i] <= 8'd0;
				in_period[i] <= 8'd0;
			end
			
			idx <= 4'd12;
			D   <= 8'd1;
			
			busy <= 1'b0;
			done <= 1'b0;
			config_error <= 1'b0;	
			
		end else begin
		
			done <= 1'b0;
			
			if (!busy) begin
				if (FSM_START) begin	
				
					bypass_config <= bypass;
					
					idx <= 4'd12; // Begin with final stage.
					D <= 8'd1;			
					M <= 8'd0;
					
					for (i = 0; i < 13; i = i + 1) begin
						out_period[i] <= 8'd0;
						in_period[i] <= 8'd0;
					end
					
					busy <= 1'b1;
					config_error <= 1'b0;
					
				end
			end else begin
			
				if (in_period_next_D > 16'd160) begin
				
					busy <= 1'b0;
					done <= 1'b1;
					config_error <= 1'b1;
					
				end else begin
					
					out_period[idx] <= D;
					in_period[idx] <= in_period_next_D[7:0];
					
					// First stage, trigger done and update final M
					if (idx == 4'd0) begin
					
						M <= in_period_next_D[7:0];
						busy <= 1'b0;
						done <= 1'b1;
						config_error <= 1'b0;
						
					end else begin
			
						D <= in_period_next_D[7:0];
						idx <= idx - 1;
						
					end
				end
			end
		end
	end
	
	genvar k;
	
	generate
		for (k = 0; k < 13; k = k + 1) begin: GEN_FLATTEN
			assign out_period_flat[8*k +: 8] = out_period[k];
			assign in_period_flat[8*k +: 8] = in_period[k];
		end
	endgenerate

endmodule
			
		
			
