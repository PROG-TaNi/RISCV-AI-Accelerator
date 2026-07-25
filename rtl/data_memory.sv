// ============================================================================
// Data Memory Module
// ============================================================================
// Description:
//   Read-write memory for program data storage (variables, stack, heap).
//   Supports byte, halfword, and word access widths with sign extension.
//
// Features:
//   - Parameterized depth (default 1024 words = 4KB)
//   - Synchronous write (on clock edge with write enable)
//   - Combinational read (zero-cycle latency)
//   - Multiple access widths: byte (8-bit), halfword (16-bit), word (32-bit)
//   - Sign extension for sub-word reads
//   - Word-aligned addressing
//   - Memory contents preserved through reset
//   - Icarus Verilog compatible implementation
// ============================================================================

`timescale 1ns / 1ps

module data_memory #(
    parameter DEPTH = 1024               // Number of 32-bit words
)(
    input  logic        clk,             // System clock
    input  logic        rst_n,           // Active-low reset (memory preserved)
    input  logic [31:0] addr,            // Byte address
    input  logic [31:0] write_data,      // Data to write
    input  logic        mem_write,       // Write enable
    input  logic        mem_read,        // Read enable
    input  logic [1:0]  mem_size,        // 00=byte, 01=halfword, 10=word
    output logic [31:0] read_data        // Read data (with sign extension)
);

    // ========================================================================
    // Memory Array - Word Addressable
    // ========================================================================
    
    logic [31:0] mem [0:DEPTH-1];
    
    // Initial memory state (zero-initialized)
    integer i;
    initial begin
        for (i = 0; i < DEPTH; i = i + 1) begin
            mem[i] = 32'h0;
        end
    end
    
    // ========================================================================
    // Address Decoding
    // ========================================================================
    
    logic [31:0] word_addr;      // Word index
    logic [1:0]  byte_offset;    // Byte offset within word
    
    assign word_addr = addr >> 2;         // Divide by 4 for word index
    assign byte_offset = addr[1:0];       // Extract byte offset
    
    // ========================================================================
    // Synchronous Write Logic
    // ========================================================================
    
    always_ff @(posedge clk) begin
        if (mem_write && (word_addr < DEPTH)) begin
            case (mem_size)
                2'b10: begin  // Word write
                    mem[word_addr] <= write_data;
                end
                
                2'b01: begin  // Halfword write
                    if (byte_offset[1] == 1'b0)
                        mem[word_addr] <= {mem[word_addr][31:16], write_data[15:0]};
                    else
                        mem[word_addr] <= {write_data[15:0], mem[word_addr][15:0]};
                end
                
                2'b00: begin  // Byte write
                    case (byte_offset)
                        2'b00: mem[word_addr] <= {mem[word_addr][31:8],  write_data[7:0]};
                        2'b01: mem[word_addr] <= {mem[word_addr][31:16], write_data[7:0], mem[word_addr][7:0]};
                        2'b10: mem[word_addr] <= {mem[word_addr][31:24], write_data[7:0], mem[word_addr][15:0]};
                        2'b11: mem[word_addr] <= {write_data[7:0],     mem[word_addr][23:0]};
                    endcase
                end
                
                default: ;
            endcase
        end
    end
    
    // ========================================================================
    // Read Logic (Combinational)
    // ========================================================================
    
    logic [31:0] rdata;
    assign rdata = (mem_read && (word_addr < DEPTH)) ? mem[word_addr] : 32'h0;
    
    always @(*) begin
        if (mem_read && (word_addr < DEPTH)) begin
            case (mem_size)
                2'b00: begin  // Byte read with sign extension
                    case (byte_offset)
                        2'b00: read_data = {{24{rdata[7]}},  rdata[7:0]};
                        2'b01: read_data = {{24{rdata[15]}}, rdata[15:8]};
                        2'b10: read_data = {{24{rdata[23]}}, rdata[23:16]};
                        2'b11: read_data = {{24{rdata[31]}}, rdata[31:24]};
                    endcase
                end
                
                2'b01: begin  // Halfword read with sign extension
                    if (byte_offset[1] == 1'b0) begin
                        read_data = {{16{rdata[15]}}, rdata[15:0]};
                    end else begin
                        read_data = {{16{rdata[31]}}, rdata[31:16]};
                    end
                end
                
                2'b10: begin  // Word read
                    read_data = rdata;
                end
                
                default: begin
                    read_data = 32'h0;
                end
            endcase
        end else begin
            // Out of range or read not enabled
            read_data = 32'h0;
        end
    end

endmodule
