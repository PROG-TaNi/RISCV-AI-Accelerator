// ============================================================================
// Branch Unit Testbench
// ============================================================================
// Description:
//   Self-checking testbench for branch_unit module.
// ============================================================================

`timescale 1ns / 1ps

module tb_branch_unit;

    logic [31:0] op_a;
    logic [31:0] op_b;
    logic [2:0]  funct3;
    logic        branch_en;
    logic        branch_taken;

    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    branch_unit dut (
        .op_a         (op_a),
        .op_b         (op_b),
        .funct3       (funct3),
        .branch_en    (branch_en),
        .branch_taken (branch_taken)
    );

    task check_branch(
        input exp_taken,
        input string description
    );
        #1;
        test_count++;
        if (branch_taken === exp_taken) begin
            $display("  [PASS] %s: Taken=%b", description, branch_taken);
            pass_count++;
        end else begin
            $display("  [FAIL] %s: Expected %b, Got %b", description, exp_taken, branch_taken);
            fail_count++;
        end
    endtask

    initial begin
        $dumpfile("sim/tb_branch_unit.vcd");
        $dumpvars(0, tb_branch_unit);

        $display("\n========================================");
        $display("Branch Unit Testbench");
        $display("========================================\n");

        // [TEST 1] BEQ
        $display("[TEST 1] BEQ Condition");
        op_a = 32'd10; op_b = 32'd10; funct3 = 3'b000; branch_en = 1'b1;
        check_branch(1'b1, "BEQ equal (10 == 10) -> Taken");

        op_a = 32'd10; op_b = 32'd20; funct3 = 3'b000; branch_en = 1'b1;
        check_branch(1'b0, "BEQ not equal (10 == 20) -> Not Taken");

        // [TEST 2] BNE
        $display("\n[TEST 2] BNE Condition");
        op_a = 32'd10; op_b = 32'd20; funct3 = 3'b001; branch_en = 1'b1;
        check_branch(1'b1, "BNE not equal (10 != 20) -> Taken");

        // [TEST 3] BLT / BGE (Signed)
        $display("\n[TEST 3] BLT and BGE (Signed)");
        op_a = -32'd5; op_b = 32'd10; funct3 = 3'b100; branch_en = 1'b1;
        check_branch(1'b1, "BLT (-5 < 10 signed) -> Taken");

        op_a = -32'd5; op_b = 32'd10; funct3 = 3'b101; branch_en = 1'b1;
        check_branch(1'b0, "BGE (-5 >= 10 signed) -> Not Taken");

        // [TEST 4] BLTU / BGEU (Unsigned)
        $display("\n[TEST 4] BLTU and BGEU (Unsigned)");
        op_a = -32'd5; op_b = 32'd10; funct3 = 3'b110; branch_en = 1'b1;
        check_branch(1'b0, "BLTU (-5 < 10 unsigned) -> Not Taken");

        op_a = -32'd5; op_b = 32'd10; funct3 = 3'b111; branch_en = 1'b1;
        check_branch(1'b1, "BGEU (-5 >= 10 unsigned) -> Taken");

        // [TEST 5] Branch Enable Disabled
        $display("\n[TEST 5] Branch Enable Disabled");
        op_a = 32'd10; op_b = 32'd10; funct3 = 3'b000; branch_en = 1'b0;
        check_branch(1'b0, "BEQ equal but branch_en=0 -> Not Taken");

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
