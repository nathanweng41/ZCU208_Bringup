`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
//
// RRC + IMR bypass for constant-I/Q tone generation
//
// bypass_filters = 0:
//   s_axis -> RRC -> IMR -> m_axis
//
// bypass_filters = 1:
//   s_axis -> hold latest I/Q -> replicate 8 times -> m_axis
//
// Input from gain control:
//   s_axis_tdata[15:0]  = I, signed 16-bit
//   s_axis_tdata[31:16] = Q, signed 16-bit
//
// Output to DAC alignment block:
//   8 complex samples per beat, 256 bits total
//
// IMPORTANT:
//   - Set bypass_filters while the stream is stopped/reset.
//   - In bypass mode, the input must be a constant I/Q value
//     if you want a constant baseband signal.
//   - The bypass holds the last accepted I/Q sample.
//   - All AXIS interfaces use the same axis_aclk.
//
//////////////////////////////////////////////////////////////////////////////////

module axis_rrc_imr_bypass_mux (

    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 axis_aclk CLK" *)
    (* X_INTERFACE_PARAMETER =
       "ASSOCIATED_BUSIF s_axis:rrc_s_axis:imr_m_axis:m_axis, ASSOCIATED_RESET axis_aresetn, FREQ_HZ 20000000" *)
    input wire axis_aclk,

    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 axis_aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
    input wire axis_aresetn,

    // 0: use RRC + IMR path
    // 1: bypass filters and repeat the latest I/Q sample
    input wire bypass_filters,


    // ------------------------------------------------------------
    // Input from gain_ctrl
    // ------------------------------------------------------------

    input  wire [31:0] s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,


    // ------------------------------------------------------------
    // Output to RRC input
    // ------------------------------------------------------------

    output wire [31:0] rrc_s_axis_tdata,
    output wire        rrc_s_axis_tvalid,
    input  wire        rrc_s_axis_tready,


    // ------------------------------------------------------------
    // Input from IMR output
    // ------------------------------------------------------------

    input  wire [255:0] imr_m_axis_tdata,
    input  wire         imr_m_axis_tvalid,
    output wire         imr_m_axis_tready,


    // ------------------------------------------------------------
    // Output to rfdc_dac_align_sat_axis
    // ------------------------------------------------------------

    output wire [255:0] m_axis_tdata,
    output wire         m_axis_tvalid,
    input  wire         m_axis_tready
);


    // ------------------------------------------------------------
    // Bypass sample storage
    //
    // held_iq format:
    //   [15:0]  = I
    //   [31:16] = Q
    // ------------------------------------------------------------

    reg [31:0] held_iq;
    reg        held_valid;


    // In bypass mode:
    //
    // - If no sample has been captured, accept the first one.
    // - Once valid, update held_iq only when the output is ready.
    //
    // This keeps the output data stable if m_axis_tready is low.
    wire bypass_input_ready;

    assign bypass_input_ready = !held_valid || m_axis_tready;


    always @(posedge axis_aclk) begin

        if (!axis_aresetn) begin

            held_iq    <= 32'd0;
            held_valid <= 1'b0;

        end
        else if (!bypass_filters) begin

            // Require a fresh sample when bypass is selected again.
            held_valid <= 1'b0;

        end
        else if (s_axis_tvalid && bypass_input_ready) begin

            held_iq    <= s_axis_tdata;
            held_valid <= 1'b1;

        end

    end


    // ------------------------------------------------------------
    // Route input to the RRC path
    //
    // In bypass mode, prevent the RRC from accepting input.
    // ------------------------------------------------------------

    assign rrc_s_axis_tdata  = s_axis_tdata;

    assign rrc_s_axis_tvalid =
        s_axis_tvalid && !bypass_filters;


    // Upstream sees the ready signal from the selected path.
    assign s_axis_tready =
        bypass_filters
        ? bypass_input_ready
        : rrc_s_axis_tready;


    // ------------------------------------------------------------
    // Route the selected output
    //
    // {8{held_iq}} produces:
    //
    //   [ 15:  0] = I
    //   [ 31: 16] = Q
    //   [ 47: 32] = I
    //   [ 63: 48] = Q
    //       ...
    //   [239:224] = I
    //   [255:240] = Q
    // ------------------------------------------------------------

    assign m_axis_tdata =
        bypass_filters
        ? {8{held_iq}}
        : imr_m_axis_tdata;


    assign m_axis_tvalid =
        bypass_filters
        ? held_valid
        : imr_m_axis_tvalid;


    // Backpressure the IMR when its output is not selected.
    assign imr_m_axis_tready =
        !bypass_filters && m_axis_tready;

endmodule