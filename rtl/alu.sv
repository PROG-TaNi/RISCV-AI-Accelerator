// ============================================================================
// Arithmetic Logic Unit (ALU) Module
// ============================================================================
// Description:
//   32-bit combinational ALU for RISC-V RV32I ISA.
//   Supports 10 fundamental operations and outputs zero flag.
//
// Operation Encoding (alu_op):
//   4'b0000: ADD  (a + b)
//   4'b0001: SUB  (a - b)
//   4'b0010: AND  (a & b)
//   4'b0011: OR   (a | b)
//   4'b0100: XOR  (a ^ b)
//   4'b0101: SLL  (a << b[4:0])
//   4'b0110: SRL  (a >> b[4:0])
//   4'b0111: SRA  ($signed(a) >>> b[4:0])
//   4'b1000: SLT  ($signed(a) < $signed(b) ? 1 : 0)
//   4'b1001: SLTU (a < b ? 1 : 0)
// ============================================================================

`timescale 1ns / 1ps

module alu (
    input  logic [31:0] a,       // First operand
    input  logic [31:0] b,       // Second operand
    input  logic [3:0]  alu_op,  // ALU operation code
    output logic [31:0] result,  // ALU computation result
    output logic        zero     // Zero flag (1 if result == 0)
);

    always @(*) begin
        case (alu_op)
            4'b0000: result = a + b;
            4'b0001: result = a - b;
            4'b0010: result = a & b;
            4'b0011: result = a | b;
            4'b0100: result = a ^ b;
            4'b0101: result = a << b[4:0];
            4'b0110: result = a >> b[4:0];
            4'b0111: result = $unsigned($signed(a) >>> b[4:0]);
            4'b1000: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            4'b1001: result = (a < b) ? 32'd1 : 32'd0;
            default: result = 32'd0;
        endcase
    end

    assign zero = (result == 32'd0);

endmodule
