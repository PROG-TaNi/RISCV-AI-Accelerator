// ============================================================================
// Program Counter (PC) Module
// ============================================================================
// Description:
//   Tracks the address of the currently executing instruction and calculates
//   the next instruction address. Supports sequential execution (PC+4) and
//   branch/jump target loading.
//
// Features:
//   - 32-bit program counter register
//   - Synchronous active-low reset to address 0x00000000
//   - Sequential increment by 4 bytes (word-aligned)
//   - Branch target loading on branch_taken signal
//   - Guaranteed word alignment (bits [1:0] always 00)
// ============================================================================

`timescale 1ns / 1ps

module pc (
    input  logic        clk,           // System clock
    input  logic        rst_n,         // Active-low synchronous reset
    input  logic        branch_taken,  // Branch condition met
    input  logic [31:0] branch_target, // Target address for branches/jumps
    output logic [31:0] pc_out         // Current program counter value
);

    // Internal PC register
    logic [31:0] pc_reg;

    // Sequential logic: Update PC on clock edge
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            // Reset: Initialize PC to address 0
            pc_reg <= 32'h00000000;
        end else if (branch_taken) begin
            // Branch/Jump: Load target address
            // Force word alignment by clearing lower 2 bits
            pc_reg <= {branch_target[31:2], 2'b00};
        end else begin
            // Normal: Increment by 4 (next instruction)
            pc_reg <= pc_reg + 32'd4;
        end
    end

    // Output assignment
    assign pc_out = pc_reg;

    // Assertions for verification
    `ifdef FORMAL
        // Property: PC must always be word-aligned
        assert property (@(posedge clk) disable iff (!rst_n)
            pc_out[1:0] == 2'b00
        ) else $error("PC not word-aligned: 0x%h", pc_out);

        // Property: After reset, PC must be zero
        assert property (@(posedge clk)
            !rst_n |=> (pc_out == 32'h00000000)
        ) else $error("PC not zero after reset");

        // Property: On normal operation, PC increments by 4
        assert property (@(posedge clk) disable iff (!rst_n)
            !branch_taken |=> (pc_out == $past(pc_out) + 4)
        ) else $error("PC did not increment by 4");
    `endif

endmodule

// ============================================================================
// End of Program Counter Module
// ============================================================================
