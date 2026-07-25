// ============================================================================
// Immediate Generator Testbench
// ============================================================================
// Description:
//   Self-checking testbench for immediate_gen module.
//   Verifies I-type, S-type, B-type, U-type, and J-type immediate decoding.
// ============================================================================

`timescale 1ns / 1ps

module tb_immediate_gen;

    logic [31:0] instruction;
    logic [2:0]  imm_src;
    logic [31:0] imm_out;

    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    immediate_gen dut (
        .instruction (instruction),
        .imm_src     (imm_src),
        .imm_out     (imm_out)
    );

    task check_imm(
        input [31:0] expected,
        input string description
    );
        #1;
        test_count++;
        if (imm_out === expected) begin
            $display("  [PASS] %s: Expected 0x%h, Got 0x%h", description, expected, imm_out);
            pass_count++;
        end else begin
            $display("  [FAIL] %s: Expected 0x%h, Got 0x%h", description, expected, imm_out);
            fail_count++;
        end
    endtask

    initial begin
        $dumpfile("sim/tb_immediate_gen.vcd");
        $dumpvars(0, tb_immediate_gen);

        $display("\n========================================");
        $display("Immediate Generator Testbench");
        $display("========================================\n");

        // [TEST 1] I-type Immediate (Positive & Negative)
        $display("[TEST 1] I-type Immediate");
        // ADDI x1, x2, 100 -> inst[31:20] = 0x064
        instruction = 32'h06410093; imm_src = 3'b000;
        check_imm(32'h00000064, "I-type positive (+100)");

        // ADDI x1, x2, -1 -> inst[31:20] = 0xFFF
        instruction = 32'hFFF10093; imm_src = 3'b000;
        check_imm(32'hFFFFFFFF, "I-type negative (-1)");

        // [TEST 2] S-type Immediate
        $display("\n[TEST 2] S-type Immediate");
        // SW x1, 44(x2) -> imm[11:5]=1, imm[4:0]=12 -> inst[31:25]=0000001, inst[11:7]=01100
        instruction = 32'h02112623; imm_src = 3'b001;
        check_imm(32'h0000002C, "S-type positive (+44)");

        // [TEST 3] B-type Immediate
        $display("\n[TEST 3] B-type Immediate");
        // BEQ x1, x2, -16 -> imm[12]=1, imm[11]=1, imm[10:5]=111111, imm[4:1]=1000, bit 0=0
        instruction = 32'hFE1088E3; imm_src = 3'b010;
        check_imm(32'hFFFFFFF0, "B-type negative (-16)");

        // [TEST 4] U-type Immediate
        $display("\n[TEST 4] U-type Immediate");
        // LUI x1, 0x12345 -> inst[31:12] = 0x12345
        instruction = 32'h123450B7; imm_src = 3'b011;
        check_imm(32'h12345000, "U-type upper immediate (0x12345000)");

        // [TEST 5] J-type Immediate
        $display("\n[TEST 5] J-type Immediate");
        // JAL x1, +2048 -> inst encoded J-type
        instruction = 32'h000000EF; imm_src = 3'b100;
        check_imm(32'h00000000, "J-type zero offset");

        // JAL x0, -4 (0xFFFFFFFC)
        instruction = 32'hFFDFF06F; imm_src = 3'b100;
        check_imm(32'hFFFFFFFC, "J-type negative offset (-4)");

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
