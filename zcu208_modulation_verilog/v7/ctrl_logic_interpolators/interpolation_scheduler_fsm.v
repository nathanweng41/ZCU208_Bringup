`timescale 1ns / 1ps

// Top-level interpolation scheduler with FSM

module interpolation_scheduler_fsm (
	input wire clk,
	input wire rst_n,
	input wire sw_reset,
	input wire [12:0] bypass, // 1 = bypass, 0 = interpolate
	input wire start,
	
	output wire [12:0] bypass_config,
    output wire [7:0] M,
	
	// Debug outputs from the period calculator
	output wire [103:0] out_period_flat,
	output wire [103:0] in_period_flat,
	
	// Enables to connect to both I and Q interpolation banks (scheduler is built in)
	output wire [12:0] out_en, 
	output wire [12:0] in_en,
	
	output wire bank_resetn,

	// DEBUG SIGNALS:
	//
	//
	// Debug main counter output
	output wire [7:0] main_count, 
	
	// Status
	output wire busy,
	output wire done,
	output wire config_error,
	output wire running
);

	localparam IDLE = 2'b00;
	localparam CALC = 2'b01;
	localparam RUN  = 2'b10;

	reg [1:0] curr_state;
	reg [1:0] next_state;
	
	wire FSM_START;
	wire FSM_RUN;
	wire event_init;
	
	wire calc_busy;
	wire calc_done;
	wire calc_error;
	
	wire [12:0] in_event;
	
	wire interpolation_resetn;
	assign interpolation_resetn = rst_n && !sw_reset;
	assign bank_resetn = interpolation_resetn;
	
	assign FSM_START = (curr_state == IDLE) && start;
	assign FSM_RUN = (curr_state == RUN);
	// Initialize event targets during CALC, only after valid period values have been computed for each filter. 
	// Event generators load their targets on the same edge that the FSM transitions from CALC to RUN.
	assign event_init = (curr_state == CALC) && calc_done && !calc_error;
	
	
	// Expose status.
	assign busy         = (curr_state == CALC);
	assign done         = calc_done;
	assign config_error = calc_error;
	assign running      = FSM_RUN;

	always @(posedge clk) begin
		if (!interpolation_resetn)
			curr_state <= IDLE;
		else
			curr_state <= next_state;
	end
	
	always @(*) begin
		next_state = curr_state;
		
		case (curr_state)
		
			IDLE: begin
				if (start)
					next_state = CALC;
			end
			
			CALC: begin
				if (calc_done) begin
					if (calc_error)
						next_state = IDLE;
					else
						next_state = RUN;
				end
			end
			
			RUN: begin
				// If calc completes, stay in run until reset. 
				next_state = RUN;
			end
			
			default: begin
				next_state = IDLE;
			end
		endcase
	end
	
	// Period calculator
	interpolation_period_calc period_calc_inst (	
		.clk (clk),
		.rst_n (interpolation_resetn),
		.bypass (bypass),
		.FSM_START (FSM_START),
		.bypass_config (bypass_config),
		.M (M),
		.out_period_flat(out_period_flat),
		.in_period_flat(in_period_flat),
		.busy (calc_busy),
		.done (calc_done),
		.config_error (calc_error)
	);
	
	// Initialize main counter
    interpolation_main_counter main_counter_inst (
		.clk (clk),
		.rst_n (interpolation_resetn),
		.FSM_RUN (FSM_RUN),
		.M (M),
		.count (main_count)
	);

	genvar i;

	generate
		for (i = 0; i < 13; i = i + 1) begin : GEN_STAGE_EVENTS

			// Output enable for stage i.
			interpolation_event_gen out_event_inst (
				.clk        (clk),
				.rst_n      (interpolation_resetn),
				.init       (event_init),
				.FSM_RUN    (FSM_RUN),
				.M          (M),
				.period     (out_period_flat[8*i +: 8]),
				.main_count (main_count),
				.event_en   (out_en[i])
			);

			// Input event for stage i.
			interpolation_event_gen in_event_inst (
				.clk        (clk),
				.rst_n      (interpolation_resetn),
				.init       (event_init),
				.FSM_RUN    (FSM_RUN),
				.M          (M),
				.period     (in_period_flat[8*i +: 8]),
				.main_count (main_count),
				.event_en   (in_event[i])
			);

			// The bypassed stage still uses out_en for its registered mux,
			// but its upsampler does not need to load new input samples.
			assign in_en[i] = in_event[i] && !bypass_config[i];

		end
	endgenerate

endmodule