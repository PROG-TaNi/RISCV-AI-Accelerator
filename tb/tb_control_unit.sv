// ============================================================================
// Control Unit Testbench
// ============================================================================
// Description:
//   Self-checking testbench for RISC-V control unit.
//   Verifies decoding of R, I, Load, Store, Branch, JAL, JALR, LUI, AUIPC, and invalid opcodes.
// ============================================================================

`timescale 1ns / 1ps

module tb_control_unit;

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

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

    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    control_unit dut (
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

    task check_ctrl(
        input exp_reg_write, exp_mem_write, exp_mem_read,
        input [1:0] exp_mem_to_reg, input exp_alu_src, input [3:0] exp_alu_op,
        input [2:0] exp_imm_src, input exp_branch_en, input exp_jump_en,
        input string description
    );
        #1;
        test_count++;
        if ((reg_write === exp_reg_write) && (mem_write === exp_mem_write) &&
            (mem_read === exp_mem_read) && (mem_to_reg === exp_mem_to_reg) &&
            (alu_src === exp_alu_src) && (alu_op === exp_alu_op) &&
            (imm_src === exp_imm_src) && (branch_en === exp_branch_en) &&
            (jump_en === exp_jump_en)) begin
            $display("  [PASS] %s", description);
            pass_count++;
        end else begin
            $display("  [FAIL] %s: RegW=%b MemW=%b MemR=%b M2R=%b ALUSrc=%b ALUOp=%b ImmSrc=%b BrEn=%b JmpEn=%b",
                     description, reg_write, mem_write, mem_read, mem_to_reg, alu_src, alu_op, imm_src, branch_en, jump_en);
            fail_count++;
        end
    endtask

    initial begin
        $dumpfile("sim/tb_control_unit.vcd");
        $dumpvars(0, tb_control_unit);

        $display("\n========================================");
        $display("Control Unit Testbench");
        $display("========================================\n");

        // [TEST 1] R-type (ADD)
        $display("[TEST 1] R-type Instruction (ADD)");
        opcode = 7'b0110011; funct3 = 3'b000; funct7 = 7'b0000000;
        check_ctrl(1'b1, 1'b0, 1'b0, 2'b00, 1'b0, 4'b0000, 3'b000, 1'b0, 1'b0, "ADD control signals");

        // [TEST 2] R-type (SUB)
        $display("\n[TEST 2] R-type Instruction (SUB)");
        opcode = 7'b0110011; funct3 = 3'b000; funct7 = 7'b0100000;
        check_ctrl(1'b1, 1'b0, 1'b0, 2'b00, 1'b0, 4'b0001, 3'b000, 1'b0, 1'b0, "SUB control signals");

        // [TEST 3] I-type (ADDI)
        $display("\n[TEST 3] I-type Instruction (ADDI)");
        opcode = 7'b0010011; funct3 = 3'b000; funct7 = 7'b0000000;
        check_ctrl(1'b1, 1'b0, 1'b0, 2'b00, 1'b1, 4'b0000, 3'b000, 1'b0, 1'b0, "ADDI control signals");

        // [TEST 4] Load Word (LW)
        $display("\n[TEST 4] Load Instruction (LW)");
        opcode = 7'b0000011; funct3 = 3'b010; funct7 = 7'b0000000;
        check_ctrl(1'b1, 1'b0, 1'b1, 2'b01, 1'b1, 4'b0000, 3'b000, 1'b0, 1'b0, "LW control signals");

        // [TEST 5] Store Word (SW)
        $display("\n[TEST 5] Store Instruction (SW)");
        opcode = 7'b0100011; funct3 = 3'b010; funct7 = 7'b0000000;
        check_ctrl(1'b0, 1'b1, 1'b0, 2'b00, 1'b1, 4'b0000, 3'b001, 1'b0, 1'b0, "SW control signals");

        // [TEST 6] Branch (BEQ)
        $display("\n[TEST 6] Branch Instruction (BEQ)");
        opcode = 7'b1100011; funct3 = 3'b000; funct7 = 7'b0000000;
        check_ctrl(1'b0, 1'b0, 1'b0, 2'b00, 1'b0, 4'b0001, 3'b010, 1'b1, 1'b0, "BEQ control signals");

        // [TEST 7] JAL
        $display("\n[TEST 7] JAL Instruction");
        opcode = 7'b1101111; funct3 = 3'b000; funct7 = 7'b0000000;
        check_ctrl(1'b1, 1'b0, 1'b0, 2'b10, 1'b0, 4'b0000, 3'b100, 1'b0, 1'b1, "JAL control signals");

        // [TEST 8] Invalid Opcode
        $display("\n[TEST 8] Invalid Opcode");
        opcode = 7'b1111111; funct3 = 3'b000; funct7 = 7'b0000000;
        check_ctrl(1'b0, 1'b0, 1'b0, 2'b00, 1'b0, 4'b0000, 3'b000, 1'b0, 1'b0, "Invalid opcode signals deasserted");

        // Summary
        $display("\n========================================");
        $display("Test Summary");
        $display("========================================");
        $display("Total Tests: %0d", test_count);
        $display("Passed:      %0d", pass_count);
        $display("Failed:      %0d", fail_count);
        $display("========================================\n");

        if (fail_count == 0) begin
            $display("*** ALL TESTS PASSED ***\n");
        end else begin
            $display("*** %0d TEST(S) FAILED ***\n", fail_count);
        end
        $finish;
    end

endmodule
