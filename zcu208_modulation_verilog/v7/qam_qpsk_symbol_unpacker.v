`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
//
// Nathan Weng 12/2026
//
// QPSK / 16-QAM Symbol Unpacker
//
// Input: 
// 	   512-bit packed QPSK/QAM symbol word from uram_play_modulation_32k
//
// mod_mode: 
//     0 = QPSK, 1 = 16-QAM
//
// Packing convention QPSK:
// 	   symbol 0 = s_axis_tdata[1:0]
// 	   symbol 1 = s_axis_tdata[3:2]
// 	   symbol 2 = s_axis_tdata[5:4]
// 	   ...
// 	   symbol 255 = s_axis_tdata[511:510]
//
// Packing convention 16-QAM:
// 	   symbol 0 = s_axis_tdata[3:0]
// 	   symbol 1 = s_axis_tdata[7:4]
// 	   symbol 2 = s_axis_tdata[11:8]
// 	   ...
// 	   symbol 127 = s_axis_tdata[511:508]
//
// Output:
// 	   qam_symbol[1:0] = I component bits
// 	   qam_symbol[3:2] = Q component bits
//
// QAM AXIS Gray mapping:
//      00 -> +MAX
//      01 -> +INNER
//      11 -> -INNER
//      10 -> -MAX
//
// QPSK symbols are converted to the four outer QAM corners:
//
//      QPSK    QAM code      I       Q
//       00      0000        +MAX    +MAX
//       01      0010        -MAX    +MAX
//       11      1010        -MAX    -MAX
//       10      1000        +MAX    -MAX
//
// Timing:
//      qam_symbol presents the current symbol while symbol_valid is high
//		
//		When symbol_advance is high at a rising edge:
//			RRC consumes the current symbol.
//			Unpacker advances to the next symbol.
//  
// Word buffering:
// 	word_reg holds the current 512-bit word.
//	The playback module holds the next word until s_axis_tready is asserted. 
//
// Underflow: 
//	underflow is set if a symbol is requested when no new word is loaded.
// 	it remains high until reset or enable is deasserted.
//
// Word boundary behavior:
// 	Before the edge:
//		word_reg holds the current word.
// 		qam_symbol presents its last symbol.
// 		Playback presents the next word with s_axis_tvalid = 1.
//  On the edge:
// 	    symbol_advance = 1:
//		RRC consumes the last symbol.
//      Unpacker accepts the next 512-bit word.
//  After the edge:
//		word_reg contains the new word. 
//      symbol_idx = 0.
//      qam_symbol presents the first symbol of the new word.
//////////////////////////////////////////////////////////////////////////////////

//Make sure parameter and interface_parameter bram_size_bytes matches mem_size
//Make sure parameter and interface_parameter BRAM_CPU_DWIDTH matches MEM_WIDTH

module qam_qpsk_symbol_unpacker (        

	 input wire clk, 
	 input wire resetn,
	 
	 input wire enable,
	 
	 // AXI-stream input: packed symbols from uramPlay modulation block.
	 input wire [511:0]        s_axis_tdata,
	 input wire				   s_axis_tvalid,
	 output wire			   s_axis_tready,

     input wire mod_mode, // 0 = QPSK, 1 = 16-QAM.
	 
	 input wire symbol_advance, // From the shared interpolation scheduler.
	 
	 // Current symbol for the I and Q mapper paths
	 output reg [3:0] qam_symbol,
	 output wire       symbol_valid,

     // Pulsed whenever one output symbol is accepted, usually used by samples_per_symbol_counter, but now used as debug.
     output wire sample_fire,
	 
	 output reg underflow,
	 
	 // Debug.
	 output reg [7:0] symbol_idx,
	 output reg 	  word_loaded
   );
   
   //localparam integer IN_WIDTH		   = 512;
   //localparam integer IDX_WIDTH		   = 8;
   
   localparam [7:0] QPSK_LAST_IDX = 8'd255;
   localparam [7:0] QAM_LAST_IDX  = 8'd127;
   
   reg [511:0] word_reg;

   // Latch the modulation mode together with each word
   // Prevents a GPIO mode change from changing interpretation halfway through an already-loaded word
   reg word_mod_mode;

   function [3:0] qpsk_to_qam;
        input [1:0] qpsk_bits;
        begin
             case (qpsk_bits)
                2'b00: qpsk_to_qam = 4'b0000; // +MAX +MAX
                2'b01: qpsk_to_qam = 4'b0010; // -MAX +MAX
                2'b11: qpsk_to_qam = 4'b1010; // -MAX -MAX
                2'b10: qpsk_to_qam = 4'b1000; // +MAX -MAX
                default: qpsk_to_qam = 4'b0000;
             endcase
        end
   endfunction
   
   /////////////////////////////////////////////////////////////////////
   // Symbol extraction from currently loaded word
   /////////////////////////////////////////////////////////////////////
  
   wire [1:0] current_qpsk_symbol;
   wire [3:0] current_qam_symbol;

   assign current_qpsk_symbol = word_reg[symbol_idx*2 +: 2];
   assign current_qam_symbol = word_reg[symbol_idx*4 +: 4];
   
   assign symbol_valid = resetn && enable && word_loaded;
   

	always @(*) begin
		if (!symbol_valid)
			qam_symbol = 4'b0000;
		else if (word_mod_mode) 
			qam_symbol = current_qam_symbol;
		else 
			qam_symbol = qpsk_to_qam(current_qpsk_symbol);
	end
	
	assign sample_fire = symbol_valid && symbol_advance;


   // Last symbol before new word
   wire last_symbol;
   assign last_symbol = word_mod_mode ? (symbol_idx == QAM_LAST_IDX) : (symbol_idx == QPSK_LAST_IDX);
   
   wire consume_last;
   assign consume_last = sample_fire && last_symbol;
   
   // Accept a new packed word when:
   // 1. No word is currently loaded, OR
   // 2. We are on the last symbol of the current word. 
   
   assign s_axis_tready = resetn && enable && (!word_loaded || consume_last);
   
   wire new_word;
   
   assign new_word = s_axis_tvalid && s_axis_tready;

always @(posedge clk) begin

	if (!resetn) begin
	
		word_reg		<= 512'd0;
		word_loaded 	<= 1'b0;
        word_mod_mode   <= 1'b0; // Default is QPSK
		symbol_idx  	<= 8'd0;	
		underflow       <= 1'b0;

	end else if (!enable) begin
	
		word_reg		<= 512'd0;
		word_loaded 	<= 1'b0;
        word_mod_mode   <= 1'b0; // Default is QPSK
		symbol_idx  	<= 8'd0;	
		underflow       <= 1'b0;
	
	end else begin
		
		// Detect a symbol request when no active word is available. Remains high until reset or disable.
		if (symbol_advance && !word_loaded) begin
			underflow <= 1'b1;
		end
		
		if (consume_last) begin
			symbol_idx <= 8'd0;
			
			if (new_word) begin
				word_reg <= s_axis_tdata;
				word_mod_mode <= mod_mode;
				word_loaded <= 1'b1;
				
			end else begin
				word_loaded <= 1'b0; // No replacement word is available yet
			end
		end else begin
			if (sample_fire) begin
				symbol_idx <= symbol_idx + 1;
			end
			
			if (new_word) begin
				word_reg <= s_axis_tdata;
				word_mod_mode <= mod_mode;
				word_loaded <= 1'b1;
				symbol_idx <= 8'd0;
			end
		end
	end
end

endmodule
			
