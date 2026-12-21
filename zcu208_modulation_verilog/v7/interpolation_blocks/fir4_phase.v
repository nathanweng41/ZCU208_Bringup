`timescale 1ns/1ps
// Four-lane, single-rate FIR; lane 0 is earliest. One real component.

module fir4_phase #(
    parameter integer NTAPS = 33,
	parameter [16*NTAPS-1:0] COEFF = {NTAPS{16'h0000}}
)(
    input wire clk,
	input wire resetn, 
	input wire ce,
    input wire signed [15:0] x0, x1, x2, x3,
    output wire signed [15:0] y0, y1, y2, y3
);
	// Split taps into 4 groups
	// Ex: E0 = [h0, h4, h8, h12,...]
	// Ex: E1 = [h1, h5, h9, h13,...]
    localparam integer PHASE_TAPS = (NTAPS+3)/4;
	
    localparam integer TERMS = 4*PHASE_TAPS;
    localparam integer DEPTH = $clog2(TERMS);
    localparam integer LEAVES = (1 << DEPTH);
    // x_delay[p][0] is lane p from the previous accepted beat.
    localparam integer HISTORY = (NTAPS < 2) ? 1 : (NTAPS+2)/4;
    reg signed [15:0] x_delay[0:3][0:HISTORY-1];
    wire signed [15:0] x[0:3];
    assign x[0] = x0; 
	assign x[1] = x1; 
	assign x[2] = x2; 
	assign x[3] = x3;

    integer lane, d;
	// Delay chain initialization, shift on each ce and in_valid
    always @(posedge clk) begin
        if (!resetn) begin
            for (lane = 0; lane < 4; lane = lane+1)
                for (d = 0; d < HISTORY; d = d+1) x_delay[lane][d] <= 0;
        end else if (ce) begin
            for (lane = 0; lane < 4; lane = lane+1) begin
                x_delay[lane][0] <= x[lane];
                for (d = 1; d < HISTORY; d = d+1) 
					x_delay[lane][d] <= x_delay[lane][d-1];
            end
        end
    end

    // y_r = sum_j sum_q h[4q + ((r-j) mod 4)] *
    //       x_j[m-q-(j>r)].  GEN_PHASE corresponds to E0..E3.
    // The 4*PHASE_TAPS leaves are followed by a balanced pipelined tree.
	
	// tree[output_lane][tree_level][position]
	// leaf 0 --> one product from E0
	// leaf 1 --> another product from E0
	//
	// Ex: E0 contributing to y0:
	// 	h[0]x0[m] + h[4]x0[m-1] + h[8]x0[m-2]
	//  x0[m] -> x0, x0[m-1] -> x_delay[0][0], ...
    wire signed [15:0] tree [0:3][0:DEPTH][0:LEAVES-1];
	
    genvar r, p, q, t, s, n;
	
    generate 
		
		// One complete FIR output path per output lane
		for (r = 0; r < 4; r = r+1) begin: GEN_OUTPUT 
	
			// Four coefficient phases: E0, E1, E2, E3
			for (p = 0; p < 4; p = p+1) begin: GEN_PHASE
			
				// Coefficients within each phase
				for (q = 0; q < PHASE_TAPS; q = q+1) begin: GEN_TAP
				
					localparam integer K = 4*q+p; // coefficient index for phase Ep
					localparam integer LEAF = p*PHASE_TAPS+q; // product index
					localparam integer INPUT_LANE = (r-p+4) % 4;
					// Infer from diagram
					localparam integer BEAT_DELAY = q + ((INPUT_LANE>r) ? 1:0);
					
					if (K < NTAPS) begin: GEN_USED
					
						wire signed [15:0] sample;				
						wire signed [15:0] coefficient;
	
						assign coefficient = COEFF[16*K +: 16];
						
						if (BEAT_DELAY == 0) begin: GEN_CURRENT
							assign sample = x[INPUT_LANE];
						end else begin: GEN_PAST
							assign sample = x_delay[INPUT_LANE][BEAT_DELAY-1];
						end
						
						(* use_dsp = "yes" *) 
						reg signed [31:0] product;
						
						always @(posedge clk) begin
							if (!resetn) 
								product <= 0;
							else if (ce) 
								product <= $signed(sample)*$signed(coefficient);
						end
						// Shift 15 to get the fractional bits out
						// shifted = product >>> 15;
						// tree_leaf = shifted[15:0];
						//
						// Since only bits [15:0] are retained after shifting, product bits are [30:15]
						// Additions only care about the lane at the end...
						assign tree[r][0][LEAF] = product[30:15];
					end else begin: GEN_UNUSED
						assign tree[r][0][LEAF] = 16'sd0;
					end
				end
			end
			
			// Fills unused inputs of the adder tree with zeros
			for (t = TERMS; t < LEAVES; t = t+1) begin: GEN_PADDING
				assign tree[r][0][t]= 16'sd0;
			end
			
			// Adds two neighboring values from the previous level and registers the results
			for (s = 1; s <= DEPTH; s = s+1) begin: GEN_SUM_STAGE
			
				for (n = 0; n < (LEAVES >> s); n = n+1) begin: GEN_SUM
					reg signed [15:0] sum_reg;
					
					always @(posedge clk) begin
						if (!resetn) 
							sum_reg <= 0;
						else if (ce) 
							sum_reg <= tree[r][s-1][2*n]+tree[r][s-1][2*n+1];
					end
					
					assign tree[r][s][n] = sum_reg;
				end
			end
    end 
	
	endgenerate
  
    assign y0 = tree[0][DEPTH][0]; 
	assign y1 = tree[1][DEPTH][0];
    assign y2 = tree[2][DEPTH][0]; 
	assign y3 = tree[3][DEPTH][0];
	
endmodule
