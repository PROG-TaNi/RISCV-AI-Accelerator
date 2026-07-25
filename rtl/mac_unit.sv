// ============================================================================
// Multiply-Accumulate (MAC) Unit Module
// ============================================================================
// Description:
//   32-bit signed multiplier with 64-bit accumulator register.
//   Computes: Accumulator = (clr_acc ? 0 : Accumulator) + (operand_a * operand_b)
// ============================================================================

`timescale 1ns / 1ps

module mac_unit (
    input  logic        clk,           // System clock
    input  logic        rst_n,         // Active-low reset
    input  logic signed [31:0] operand_a,  // 32-bit signed operand A
    input  logic signed [31:0] operand_b,  // 32-bit signed operand B
    input  logic        accumulate_en, // 1: accumulate product, 0: hold/load product
    input  logic        clr_acc,       // 1: clear accumulator to 0
    output logic signed [63:0] result   // 64-bit accumulated result
);

    logic signed [63:0] product;
    logic signed [63:0] acc_reg;

    assign product = $signed(operand_a) * $signed(operand_b);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            acc_reg <= 64'sd0;
        end else if (clr_acc) begin
            acc_reg <= 64'sd0;
        end else if (accumulate_en) begin
            acc_reg <= acc_reg + product;
        end
    end

    assign result = acc_reg;

endmodule
