// ============================================================================
// Instruction Memory Module
// ============================================================================
// Description:
//   Read-only memory storing RISC-V machine code instructions.
//   Provides combinational read access for instruction fetch.
//
// Features:
//   - Parameterized depth (default 1024 words = 4KB)
//   - Combinational read (zero-cycle latency)
//   - Initialization from hex file using $readmemh
//   - Word-aligned addressing (byte address → word index)
//   - Returns NOP (0x00000013 = ADDI x0, x0, 0) for out-of-range addresses
//   - Read-only (no write port)
// ============================================================================

`timescale 1ns / 1ps

module instruction_memory #(
    parameter DEPTH = 1024,              // Number of 32-bit instruction words
    parameter INIT_FILE = ""             // Optional initialization file
)(
    input  logic [31:0] addr,            // Byte address (word-aligned)
    output logic [31:0] instruction      // Fetched instruction
);

    // ========================================================================
    // Memory Array
    // ========================================================================
    
    logic [31:0] mem [0:DEPTH-1];
    
    // ========================================================================
    // Initialization
    // ========================================================================
    
    initial begin
        // Initialize all memory to NOP instruction
        for (int i = 0; i < DEPTH; i++) begin
            mem[i] = 32'h00000013;  // NOP = ADDI x0, x0, 0
        end
        
        // Load program from hex file if specified
        if (INIT_FILE != "") begin
            $display("[IMEM] Loading program from %s", INIT_FILE);
            $readmemh(INIT_FILE, mem);
            $display("[IMEM] Program loaded successfully");
        end
    end
    
    // ========================================================================
    // Read Logic
    // ========================================================================
    
    // Convert byte address to word index
    logic [31:0] word_addr;
    assign word_addr = addr[31:2];  // Drop lower 2 bits (word-aligned)
    
    // Combinational read with bounds checking
    always_comb begin
        if (word_addr < DEPTH) begin
            // Valid address: return instruction
            instruction = mem[word_addr];
        end else begin
            // Out of range: return NOP
            instruction = 32'h00000013;
        end
    end
    
    // ========================================================================
    // Assertions for Verification
    // ========================================================================
    
    `ifdef FORMAL
        // Property: Output must be stable for same input
        assert property (@(addr)
            ##1 ($stable(addr) |-> $stable(instruction))
        ) else $error("Instruction changed with stable address");
        
        // Property: Word alignment check
        assert property (
            (addr[1:0] == 2'b00) || (instruction == 32'h00000013)
        ) else $warning("Unaligned address detected: 0x%h", addr);
    `endif

endmodule

// ============================================================================
// End of Instruction Memory Module
// ============================================================================
