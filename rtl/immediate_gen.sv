// ============================================================================
// Immediate Generator Module
// ============================================================================
// Description:
//   Extracts and sign-extends immediate values from 32-bit RISC-V instructions.
//
// Formats (imm_src):
//   3'b000: I-type -> inst[31:20]
//   3'b001: S-type -> {inst[31:25], inst[11:7]}
//   3'b010: B-type -> {inst[31], inst[7], inst[30:25], inst[11:8], 1'b0}
//   3'b011: U-type -> {inst[31:12], 12'b0}
//   3'b100: J-type -> {inst[31], inst[19:12], inst[20], inst[30:21], 1'b0}
// ============================================================================

`timescale 1ns / 1ps

module immediate_gen (
    input  logic [31:0] instruction, // 32-bit instruction word
    input  logic [2:0]  imm_src,     // Immediate type selector
    output logic [31:0] imm_out      // Extracted and sign-extended immediate
);

    always @(*) begin
        case (imm_src)
            // I-type: 12-bit signed immediate from inst[31:20]
            3'b000: imm_out = {{20{instruction[31]}}, instruction[31:20]};

            // S-type: 12-bit signed immediate from inst[31:25] and inst[11:7]
            3'b001: imm_out = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};

            // B-type: 13-bit signed branch offset (bit 0 is 0)
            3'b010: imm_out = {{19{instruction[31]}}, instruction[31], instruction[7], instruction[30:25], instruction[11:8], 1'b0};

            // U-type: 20-bit upper immediate shifted by 12 bits
            3'b011: imm_out = {instruction[31:12], 12'h000};

            // J-type: 21-bit signed jump offset (bit 0 is 0)
            3'b100: imm_out = {{12{instruction[31]}}, instruction[19:12], instruction[20], instruction[30:21], 1'b0};

            default: imm_out = 32'h00000000;
        endcase
    end

endmodule
