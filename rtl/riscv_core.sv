// ============================================================================
// RISC-V Single-Cycle Core Module
// ============================================================================
// Description:
//   Fully integrated RISC-V RV32I single-cycle processor core.
//   Interconnects PC, Register File, ALU, Immediate Generator, Control Unit,
//   and Branch Unit. Provides interfaces to Instruction and Data Memory.
// ============================================================================

`timescale 1ns / 1ps

module riscv_core (
    input  logic        clk,             // System clock
    input  logic        rst_n,           // Active-low synchronous reset
    
    // Instruction Memory Interface
    output logic [31:0] instr_addr,      // PC address to Instruction Memory
    input  logic [31:0] instruction,     // Instruction fetched from Instruction Memory
    
    // Data Memory / Memory Bus Interface
    output logic [31:0] data_addr,       // Address to Data Memory / Bus
    output logic [31:0] data_write_data, // Write data to Data Memory / Bus
    input  logic [31:0] data_read_data,  // Read data from Data Memory / Bus
    output logic        data_mem_write,  // Write enable to Data Memory / Bus
    output logic        data_mem_read,   // Read enable to Data Memory / Bus
    output logic [1:0]  data_mem_size    // Access size (00:Byte, 01:Halfword, 10:Word)
);

    // ========================================================================
    // Internal Signals
    // ========================================================================
    logic [31:0] pc_current;
    logic [31:0] pc_next_branch_target;
    logic        pc_branch_taken;

    // Instruction Decode Fields
    logic [6:0]  opcode;
    logic [4:0]  rd_addr;
    logic [2:0]  funct3;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic [6:0]  funct7;

    assign opcode   = instruction[6:0];
    assign rd_addr  = instruction[11:7];
    assign funct3   = instruction[14:12];
    assign rs1_addr = instruction[19:15];
    assign rs2_addr = instruction[24:20];
    assign funct7   = instruction[31:25];

    // Control Signals
    logic       reg_write;
    logic       mem_write;
    logic       mem_read;
    logic [1:0] mem_to_reg;
    logic       alu_src;
    logic [3:0] alu_op;
    logic [2:0] imm_src;
    logic       branch_en;
    logic       jump_en;
    logic       jalr_sel;
    logic [1:0] mem_size;

    // Register File Signals
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [31:0] rd_write_data;

    // Immediate & ALU Signals
    logic [31:0] imm_out;
    logic [31:0] alu_operand_a;
    logic [31:0] alu_operand_b;
    logic [31:0] alu_result;
    logic        alu_zero;

    // Branch Signals
    logic branch_taken;

    // ========================================================================
    // Module Instantiations
    // ========================================================================

    // 1. Program Counter
    pc pc_inst (
        .clk           (clk),
        .rst_n         (rst_n),
        .branch_taken  (pc_branch_taken),
        .branch_target (pc_next_branch_target),
        .pc_out        (pc_current)
    );
    assign instr_addr = pc_current;

    // 2. Control Unit
    control_unit control_inst (
        .opcode     (opcode),
        .funct3     (funct3),
        .funct7     (funct7),
        .reg_write  (reg_write),
        .mem_write  (mem_write),
        .mem_read   (mem_read),
        .mem_to_reg (mem_to_reg),
        .alu_src    (alu_src),
        .alu_op     (alu_op),
        .imm_src    (imm_src),
        .branch_en  (branch_en),
        .jump_en    (jump_en),
        .jalr_sel   (jalr_sel),
        .mem_size   (mem_size)
    );

    // 3. Register File
    register_file reg_file_inst (
        .clk        (clk),
        .rst_n      (rst_n),
        .rs1_addr   (rs1_addr),
        .rs2_addr   (rs2_addr),
        .rd_addr    (rd_addr),
        .write_data (rd_write_data),
        .reg_write  (reg_write),
        .rs1_data   (rs1_data),
        .rs2_data   (rs2_data)
    );

    // 4. Immediate Generator
    immediate_gen imm_gen_inst (
        .instruction (instruction),
        .imm_src     (imm_src),
        .imm_out     (imm_out)
    );

    // 5. ALU Operands Mux & ALU Instance
    assign alu_operand_a = (opcode == 7'b0010111) ? pc_current : rs1_data; // AUIPC uses PC
    assign alu_operand_b = (alu_src == 1'b1) ? imm_out : rs2_data;

    alu alu_inst (
        .a      (alu_operand_a),
        .b      (alu_operand_b),
        .alu_op (alu_op),
        .result (alu_result),
        .zero   (alu_zero)
    );

    // 6. Branch Unit
    branch_unit branch_inst (
        .op_a         (rs1_data),
        .op_b         (rs2_data),
        .funct3       (funct3),
        .branch_en    (branch_en),
        .branch_taken (branch_taken)
    );

    // ========================================================================
    // Target Address Calculation & Branch Control
    // ========================================================================
    assign pc_branch_taken = branch_taken | jump_en;

    logic [31:0] branch_or_jal_target;
    logic [31:0] jalr_target;

    assign branch_or_jal_target = pc_current + imm_out;
    assign jalr_target          = {alu_result[31:1], 1'b0}; // Clear LSB for JALR

    assign pc_next_branch_target = (jalr_sel) ? jalr_target : branch_or_jal_target;

    // ========================================================================
    // Memory Interface Outputs
    // ========================================================================
    assign data_addr       = alu_result;
    assign data_write_data = rs2_data;
    assign data_mem_write  = mem_write;
    assign data_mem_read   = mem_read;
    assign data_mem_size   = mem_size;

    // ========================================================================
    // Writeback Mux to Register File
    // ========================================================================
    always @(*) begin
        case (mem_to_reg)
            2'b00: rd_write_data = alu_result;              // ALU Result
            2'b01: rd_write_data = data_read_data;          // Data Memory Read
            2'b10: rd_write_data = pc_current + 32'd4;      // Return Address for JAL/JALR
            2'b11: rd_write_data = imm_out;                 // LUI Immediate
            default: rd_write_data = 32'h00000000;
        endcase
    end

endmodule
