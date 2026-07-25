// ============================================================================
// Register File Module
// ============================================================================
// Description:
//   32 x 32-bit general purpose register file for RISC-V RV32I.
//   Supports dual combinational read ports and single synchronous write port.
//
// Features:
//   - 32 general purpose registers (x0 through x31)
//   - x0 hardwired to 32'h00000000 (writes ignored)
//   - Dual combinational read ports (rs1_data, rs2_data)
//   - Synchronous write port on posedge clk when reg_write is asserted
// ============================================================================

`timescale 1ns / 1ps

module register_file (
    input  logic        clk,        // System clock
    input  logic        rst_n,      // Active-low reset
    input  logic [4:0]  rs1_addr,   // Read register 1 address
    input  logic [4:0]  rs2_addr,   // Read register 2 address
    input  logic [4:0]  rd_addr,    // Write register address
    input  logic [31:0] write_data, // Data to write to rd
    input  logic        reg_write,  // Write enable
    output logic [31:0] rs1_data,   // Read data 1
    output logic [31:0] rs2_data    // Read data 2
);

    // 32 x 32-bit register storage array
    logic [31:0] regs [0:31];

    // ========================================================================
    // Synchronous Write Logic (x0 ignored)
    // ========================================================================
    integer i;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < 32; i = i + 1) begin
                regs[i] <= 32'h00000000;
            end
        end else if (reg_write && (rd_addr != 5'd0)) begin
            regs[rd_addr] <= write_data;
        end
    end

    // ========================================================================
    // Combinational Read Logic (x0 hardwired to 0)
    // ========================================================================
    assign rs1_data = (rs1_addr == 5'd0) ? 32'h00000000 : regs[rs1_addr];
    assign rs2_data = (rs2_addr == 5'd0) ? 32'h00000000 : regs[rs2_addr];

endmodule
