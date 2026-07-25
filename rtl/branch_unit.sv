// ============================================================================
// Branch Unit Module
// ============================================================================
// Description:
//   Combinational evaluator for RISC-V branch conditions based on funct3.
// ============================================================================

`timescale 1ns / 1ps

module branch_unit (
    input  logic [31:0] op_a,         // First operand (rs1)
    input  logic [31:0] op_b,         // Second operand (rs2)
    input  logic [2:0]  funct3,       // Branch condition type (funct3)
    input  logic        branch_en,    // Branch instruction enable from control unit
    output logic        branch_taken  // 1 if branch condition met and branch_en is active
);

    logic cond_met;

    always @(*) begin
        case (funct3)
            3'b000: cond_met = (op_a == op_b);                                // BEQ
            3'b001: cond_met = (op_a != op_b);                                // BNE
            3'b100: cond_met = ($signed(op_a) < $signed(op_b));               // BLT
            3'b101: cond_met = ($signed(op_a) >= $signed(op_b));              // BGE
            3'b110: cond_met = (op_a < op_b);                                 // BLTU
            3'b111: cond_met = (op_a >= op_b);                                // BGEU
            default: cond_met = 1'b0;
        endcase
    end

    assign branch_taken = branch_en & cond_met;

endmodule
