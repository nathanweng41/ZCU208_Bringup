`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
//
// Nathan Weng 12/2026
//
// QPSK / 16-QAM Symbol Unpacker
//
// FIFO input:
//   word_data = 512-bit word at the front of the FIFO
//   empty     = FIFO has no word available
//   read_en   = consume the FIFO word on the next rising edge
//
// Modulation mode: 
//    00 = QPSK,
//	  01 = 16-QAM,
//    10 = 64-QAM,
//    11 = 256-QAM
//
// Packing convention: 
//
//		QPSK:
// 	   symbol 0 = s_axis_tdata[1:0]
// 	   symbol 1 = s_axis_tdata[3:2]
// 	   symbol 2 = s_axis_tdata[5:4]
// 	   ...
// 	   symbol 255 = s_axis_tdata[511:510]
//
// 		16-QAM:
// 	   symbol 0 = s_axis_tdata[3:0]
// 	   symbol 1 = s_axis_tdata[7:4]
// 	   symbol 2 = s_axis_tdata[11:8]
// 	   ...
// 	   symbol 127 = s_axis_tdata[511:508]
//
//   	64-QAM:
//     symbol 0 = word[5:0]
//     symbol 1 = word[11:6]
//     ...
//     symbol 84 = word[509:504]
//     word[511:510] is unused
//
//		256-QAM:
//	   symbol 0 = word[7:0]
//	   symbol 1 = word[15:8]
//
// Output:
// 	  symbol_out = raw symbol bits, zero-extended to 8 bits
// 	  symbol_valid = current symbol is valid
//
// Timing:
//	  The mapper sees the current symbol while symbol_valid is high.
//	  On a rising edge where symbol_advance and symbol_valid are high:
//		The current symbol is consumed. The unpacker advances to the next symbol.
//
// Underflow: 
//	  Underflow is set if symbol_advance occurs while no symbol is valid. It stays high until reset or disable is asserted.
//
//////////////////////////////////////////////////////////////////////////////////

//Make sure parameter and interface_parameter bram_size_bytes matches mem_size
//Make sure parameter and interface_parameter BRAM_CPU_DWIDTH matches MEM_WIDTH

module symbol_unpacker_256 (        

	 input wire clk, 
	 input wire resetn,
	 input wire enable,
	 
	 // FIFO input
	 input wire [511:0]        word_data,
	 input wire				   empty,
	 output wire			   read_en,

     input wire [1:0] mod_mode, // See above for mapping
	 
	 input wire symbol_advance, // From the shared interpolation scheduler.
	 
	 // Output to mapper
	 output reg [7:0] symbol_out,
	 output wire      symbol_valid,

     // Pulsed whenever one output symbol is accepted, usually used by samples_per_symbol_counter, but now used as debug.
     output wire sample_fire,
	 
	 // All debug
	 output reg underflow,
	 output reg [7:0] symbol_idx,
	 output reg 	  word_loaded
   );
   
   //localparam [7:0] QPSK_LAST_IDX = 8'd255;
   //localparam [7:0] QAM_LAST_IDX  = 8'd127;
   
   reg [511:0] word_reg;

   // Latch the modulation mode together with each word
   // Prevents a GPIO mode change from changing interpretation halfway through an already-loaded word
   reg [1:0] word_mod_mode;
   
   reg [7:0] last_idx;
   
   wire last_symbol;
   wire consume_last;

   always @(*) begin
		case (word_mod_mode)
			2'b00: last_idx = 8'd255; // QPSK: 256 symbols
			2'b01: last_idx = 8'd127; // 16-QAM: 128 symbols
			2'b10: last_idx = 8'd84;  // 64-QAM: 85 symbols
			2'b11: last_idx = 8'd63;  // 256-QAM: 64 symbols
			default: last_idx = 8'd255;
		endcase
   end
		
   assign symbol_valid = resetn && enable && word_loaded;	

   assign sample_fire = symbol_valid && symbol_advance;  

   assign last_symbol = (symbol_idx == last_idx);

   assign consume_last = sample_fire && last_symbol;
   
   /////////////////////////////////////////////////////////////////////
   // Symbol extraction from currently loaded word
   /////////////////////////////////////////////////////////////////////
  
   always @(*) begin
	symbol_out = 8'd0;
	if (symbol_valid) begin
		case (word_mod_mode)
			2'b00: symbol_out[1:0] = word_reg[symbol_idx*2 +: 2];
			2'b01: symbol_out[3:0] = word_reg[symbol_idx*4 +: 4];
			2'b10: symbol_out[5:0] = word_reg[symbol_idx*6 +: 6];
			2'b11: symbol_out[7:0] = word_reg[symbol_idx*8 +: 8];
			default: symbol_out[1:0] = word_reg[symbol_idx*2 +: 2];
		endcase
	end
   end

   
   // Accept a new packed word when:
   // 1. No word is currently loaded, OR
   // 2. We are on the last symbol of the current word. 
   
   assign read_en = resetn && enable && !empty && (!word_loaded || consume_last);


   always @(posedge clk) begin

		if (!resetn || !enable) begin
		
			word_reg		<= 512'd0;
			word_mod_mode   <= 2'b00; // Default is QPSK
			word_loaded 	<= 1'b0;
			symbol_idx  	<= 8'd0;	
			underflow       <= 1'b0;
		
		end else begin
			
			// Detect a symbol request when no active word is available. Remains high until reset or disable.
			if (symbol_advance && !word_loaded) begin
				underflow <= 1'b1;
			end
			
			if (read_en) begin
				word_reg <= word_data;
				word_mod_mode <= mod_mode;
				word_loaded <= 1'b1;
				symbol_idx <= 8'd0;
			
			end else if (sample_fire) begin
				// Last symbol consumed and FIFO is still empty
				if (last_symbol) begin
					word_loaded <= 1'b0;
					symbol_idx <= 8'd0;
				end else begin
					symbol_idx <= symbol_idx + 1;
					word_loaded <= 1'b1;
				end
			end
		end
   end
endmodule
