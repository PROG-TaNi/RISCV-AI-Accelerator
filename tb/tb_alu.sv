// ============================================================================
// ALU Testbench
// ============================================================================
// Description:
//   Self-checking testbench for 32-bit ALU.
//   Verifies ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU, zero flag, and edge cases.
// ============================================================================

`timescale 1ns / 1ps

module tb_alu;

    // Signals
    logic [31:0] a;
    logic [31:0] b;
    logic [3:0]  alu_op;
    logic [31:0] result;
    logic        zero;

    // Test tracking
    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    // Instantiate DUT
    alu dut (
        .a      (a),
        .b      (b),
        .alu_op (alu_op),
        .result (result),
        .zero   (zero)
    );

    // Helper task
    task check_alu(
        input [31:0] exp_result,
        input        exp_zero,
        input string description
    );
        #1;
        test_count++;
        if ((result === exp_result) && (zero === exp_zero)) begin
            $display("  [PASS] %s: Result=0x%h, Zero=%b", description, result, zero);
            pass_count++;
        end else begin
            $display("  [FAIL] %s: Expected (0x%h, Z=%b), Got (0x%h, Z=%b)", 
                     description, exp_result, exp_zero, result, zero);
            fail_count++;
        end
    endtask

    initial begin
        $dumpfile("sim/tb_alu.vcd");
        $dumpvars(0, tb_alu);

        $display("\n========================================");
        $display("ALU Testbench");
        $display("========================================\n");

        // [TEST 1] ADD
        $display("[TEST 1] ADD Operation");
        a = 32'd15; b = 32'd27; alu_op = 4'b0000;
        check_alu(32'd42, 1'b0, "ADD positive numbers");

        a = 32'd15; b = -32'd15; alu_op = 4'b0000;
        check_alu(32'd0, 1'b1, "ADD zero result");

        // [TEST 2] SUB
        $display("\n[TEST 2] SUB Operation");
        a = 32'd100; b = 32'd40; alu_op = 4'b0001;
        check_alu(32'd60, 1'b0, "SUB positive numbers");

        a = 32'd50; b = 32'd50; alu_op = 4'b0001;
        check_alu(32'd0, 1'b1, "SUB equal numbers (Zero flag)");

        // [TEST 3] AND / OR / XOR
        $display("\n[TEST 3] Logical Operations (AND, OR, XOR)");
        a = 32'hFF00FF00; b = 32'hF0F0F0F0; alu_op = 4'b0010;
        check_alu(32'hF000F000, 1'b0, "AND operation");

        a = 32'hFF00FF00; b = 32'hF0F0F0F0; alu_op = 4'b0011;
        check_alu(32'hFFF0FFF0, 1'b0, "OR operation");

        a = 32'hFF00FF00; b = 32'hF0F0F0F0; alu_op = 4'b0100;
        check_alu(32'h0FF00FF0, 1'b0, "XOR operation");

        // [TEST 4] SLL / SRL / SRA
        $display("\n[TEST 4] Shift Operations (SLL, SRL, SRA)");
        a = 32'h00000001; b = 32'd4; alu_op = 4'b0101;
        check_alu(32'h00000010, 1'b0, "SLL by 4");

        a = 32'h80000000; b = 32'd4; alu_op = 4'b0110;
        check_alu(32'h08000000, 1'b0, "SRL by 4");

        a = 32'h80000000; b = 32'd4; alu_op = 4'b0111;
        check_alu(32'hF8000000, 1'b0, "SRA signed negative by 4");

        // [TEST 5] SLT / SLTU
        $display("\n[TEST 5] Comparison Operations (SLT, SLTU)");
        a = -32'd5; b = 32'd10; alu_op = 4'b1000;
        check_alu(32'd1, 1'b0, "SLT (-5 < 10 signed -> 1)");

        a = -32'd5; b = 32'd10; alu_op = 4'b1001;
        check_alu(32'd0, 1'b1, "SLTU (-5 < 10 unsigned -> 0)");

        a = 32'd10; b = 32'd20; alu_op = 4'b1001;
        check_alu(32'd1, 1'b0, "SLTU (10 < 20 unsigned -> 1)");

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
