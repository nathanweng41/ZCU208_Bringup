`timescale 1ns / 1ps

// -----------------------------------------------------------------------------
// Controller + 13-stage interpolation bank for one component.
//
// Instantiate this module twice for I AND Q
//
// Four consecutive samples per beat:
//   s0 / m0 = earliest sample
//   s3 / m3 = latest sample
//
// input_advance:
//   High when stage 0 will capture an input beat on the next rising edge.
//   The source must present valid input samples before that edge.
//
// This module does not include the RRC or RFDC gearbox.
// -----------------------------------------------------------------------------

module interpolation_chain_top (

    input wire clk,

    // Processor-system reset: active low.
    input wire rst_n,

    // Software-controlled reset: active high.
    input wire sw_reset,

    // 1 = bypass stage, 0 = use interpolation stage.
    input wire [12:0] bypass,

    // Begin a configuration while the scheduler is idle.
    input wire start,

    // Four consecutive input samples.
    input wire [15:0] s0,
    input wire [15:0] s1,
    input wire [15:0] s2,
    input wire [15:0] s3,

    // Input beat is consumed on the next rising edge when high.
    output wire input_advance,

    // Four consecutive output samples.
    output wire [15:0] m0,
    output wire [15:0] m1,
    output wire [15:0] m2,
    output wire [15:0] m3,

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

    // controller reset output for the interpolation bank.
    wire bank_resetn;

    // Internal period signals. These can be viewed under the controller hierarchy during simulation.
    wire [103:0] out_period_flat;
    wire [103:0] in_period_flat;

    // -------------------------------------------------------------------------
    // Scheduler
    // -------------------------------------------------------------------------

    interpolation_scheduler_fsm scheduler_inst (
        .clk             (clk),
        .rst_n           (rst_n),
        .sw_reset        (sw_reset),

        .bypass          (bypass),
        .start           (start),

        .bypass_config   (bypass_config),
        .M               (M),

        .out_period_flat (out_period_flat),
        .in_period_flat  (in_period_flat),

        .out_en          (out_en),
        .in_en           (in_en),

        .bank_resetn     (bank_resetn),
        .main_count      (main_count),

        .busy            (busy),
        .done            (done),
        .config_error    (config_error),
        .running         (running)
    );

    // -------------------------------------------------------------------------
    // Input-consumption event
    // -------------------------------------------------------------------------

    // If stage 0 is bypassed, its registered bypass mux captures the input on out_en[0]. If stage 0 is active, its upsampler captures on in_en[0].
	// When input_advance is high, load new s0-s4
    assign input_advance = running && bank_resetn && (bypass_config[0] ? out_en[0] : in_en[0]);

    // -------------------------------------------------------------------------
    // Interpolation bank
    // -------------------------------------------------------------------------

    interpolation_bank13 bank_inst (
        .clk       (clk),
        .resetn    (bank_resetn),

        .in_en     (in_en),
        .out_en    (out_en),
        .bypass    (bypass_config),

        .s0        (s0),
        .s1        (s1),
        .s2        (s2),
        .s3        (s3),

        .m0        (m0),
        .m1        (m1),
        .m2        (m2),
        .m3        (m3),

        .last_beat (last_beat)
    );

endmodule