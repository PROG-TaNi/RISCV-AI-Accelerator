// ============================================================================
// Control Unit Module
// ============================================================================
// Description:
//   Decoder generating control signals from RISC-V instruction opcode, funct3, and funct7.
// ============================================================================

`timescale 1ns / 1ps

module control_unit (
    input  logic [6:0] opcode,     // Instruction opcode [6:0]
    input  logic [2:0] funct3,     // Instruction funct3 [14:12]
    input  logic [6:0] funct7,     // Instruction funct7 [31:25]
    output logic       reg_write,  // Register file write enable
    output logic       mem_write,  // Data memory write enable
    output logic       mem_read,   // Data memory read enable
    output logic [1:0] mem_to_reg, // Result selector (00:ALU, 01:Mem, 10:PC+4, 11:Imm)
    output logic       alu_src,    // ALU second operand (0:rs2, 1:imm)
    output logic [3:0] alu_op,     // ALU operation code
    output logic [2:0] imm_src,    // Immediate type (000:I, 001:S, 010:B, 011:U, 100:J)
    output logic       branch_en,  // Branch enable
    output logic       jump_en,    // Unconditional jump enable
    output logic       jalr_sel,   // JALR target source (0:PC+imm, 1:rs1+imm)
    output logic [1:0] mem_size    // Access size (00:Byte, 01:Halfword, 10:Word)
);

    always @(*) begin
        // Default control values (deasserted)
        reg_write  = 1'b0;
        mem_write  = 1'b0;
        mem_read   = 1'b0;
        mem_to_reg = 2'b00;
        alu_src    = 1'b0;
        alu_op     = 4'b0000;
        imm_src    = 3'b000;
        branch_en  = 1'b0;
        jump_en    = 1'b0;
        jalr_sel   = 1'b0;
        mem_size   = 2'b10;

        case (opcode)
            // R-type Instructions
            7'b0110011: begin
                reg_write = 1'b1;
                alu_src   = 1'b0;
                case (funct3)
                    3'b000: alu_op = (funct7[5]) ? 4'b0001 : 4'b0000; // SUB : ADD
                    3'b001: alu_op = 4'b0101; // SLL
                    3'b010: alu_op = 4'b1000; // SLT
                    3'b011: alu_op = 4'b1001; // SLTU
                    3'b100: alu_op = 4'b0100; // XOR
                    3'b101: alu_op = (funct7[5]) ? 4'b0111 : 4'b0110; // SRA : SRL
                    3'b110: alu_op = 4'b0011; // OR
                    3'b111: alu_op = 4'b0010; // AND
                endcase
            end

            // I-type ALU Instructions
            7'b0010011: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                imm_src   = 3'b000;
                case (funct3)
                    3'b000: alu_op = 4'b0000; // ADDI
                    3'b001: alu_op = 4'b0101; // SLLI
                    3'b010: alu_op = 4'b1000; // SLTI
                    3'b011: alu_op = 4'b1001; // SLTIU
                    3'b100: alu_op = 4'b0100; // XORI
                    3'b101: alu_op = (funct7[5]) ? 4'b0111 : 4'b0110; // SRAI : SRLI
                    3'b110: alu_op = 4'b0011; // ORI
                    3'b111: alu_op = 4'b0010; // ANDI
                endcase
            end

            // Load Instructions (LB, LH, LW, LBU, LHU)
            7'b0000011: begin
                reg_write  = 1'b1;
                mem_read   = 1'b1;
                mem_to_reg = 2'b01;
                alu_src    = 1'b1;
                alu_op     = 4'b0000; // Address calculation (rs1 + imm)
                imm_src    = 3'b000;
                mem_size   = funct3[1:0];
            end

            // Store Instructions (SB, SH, SW)
            7'b0100011: begin
                mem_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = 4'b0000; // Address calculation (rs1 + imm)
                imm_src   = 3'b001;  // S-type
                mem_size  = funct3[1:0];
            end

            // Branch Instructions (BEQ, BNE, BLT, BGE, BLTU, BGEU)
            7'b1100011: begin
                branch_en = 1'b1;
                alu_src   = 1'b0;
                alu_op    = 4'b0001; // SUB for comparison
                imm_src   = 3'b010;  // B-type
            end

            // JAL (Jump and Link)
            7'b1101111: begin
                reg_write  = 1'b1;
                jump_en    = 1'b1;
                mem_to_reg = 2'b10;  // Return address PC+4
                imm_src    = 3'b100;  // J-type
                jalr_sel   = 1'b0;
            end

            // JALR (Jump and Link Register)
            7'b1100111: begin
                reg_write  = 1'b1;
                jump_en    = 1'b1;
                mem_to_reg = 2'b10;  // Return address PC+4
                alu_src    = 1'b1;
                alu_op     = 4'b0000;
                imm_src    = 3'b000;  // I-type
                jalr_sel   = 1'b1;    // Target = rs1 + imm
            end

            // LUI (Load Upper Immediate)
            7'b0110111: begin
                reg_write  = 1'b1;
                mem_to_reg = 2'b11;  // Immediate value
                imm_src    = 3'b011;  // U-type
            end

            // AUIPC (Add Upper Immediate to PC)
            7'b0010111: begin
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                alu_op     = 4'b0000;
                imm_src    = 3'b011;  // U-type
            end

            default: ; // Invalid opcode handling: all control signals remain 0
        endcase
    end

endmodule
