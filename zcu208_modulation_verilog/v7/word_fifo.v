`timescale 1ns / 1ps

// Four-word, same-clock FIFO. Output is first-word fall-through.
// FIFO storage is described as registers with combinational read; check Vivado
// synthesis/timing if a memory-mapped implementation is required.
module word_fifo (
    input wire clk, 
	input wire resetn, 
	input wire enable,
	
	// Input AXI-Stream
    input wire [511:0] s_axis_tdata,
	input wire s_axis_tvalid, 
	output wire s_axis_tready,
	
	// Output 
    output wire [511:0] word_data, 
	output wire empty,
	input wire read_en,
	
	// Debug / status
	output wire full,
    output reg [2:0] word_count
);
    reg [511:0] fifo_mem [0:3];
	
    reg [1:0] wr_ptr;
	reg [1:0] rd_ptr;
	
	// Removes current word from FIFO
    wire pop;
	
	// Push writes a word into the FIFO
	wire push;
	
	assign empty = (word_count == 3'd0);
	assign full = (word_count == 3'd4);
	
	assign word_data = fifo_mem[rd_ptr];
	assign pop = resetn && enable && read_en && !empty;
	
	// FIFO accepts a word if:
	// 	1. It is not full, OR
	//  2. It is full but the unpacker removes a word on this edge
	assign s_axis_tready = resetn && enable && (!full || pop);
	
	assign push = s_axis_tvalid && s_axis_tready;

    always @(posedge clk) begin
	
        if (!resetn || !enable) begin
            wr_ptr <= 0;
			rd_ptr <= 0;
			word_count <= 0;
			
        end else begin
		
            if (push) begin 
				fifo_mem[wr_ptr] <= s_axis_tdata;
				wr_ptr <= wr_ptr + 2'd1; 
			end
			
            if (pop) begin
				rd_ptr <= rd_ptr + 2'd1;
			end
			
            case ({push,pop})
			
                2'b10: word_count <= word_count + 3'd1;
				
                2'b01: word_count <= word_count - 3'd1;
				
                default: word_count <= word_count;
				
            endcase
        end
    end
endmodule