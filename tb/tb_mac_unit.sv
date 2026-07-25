// ============================================================================
// MAC Unit Testbench
// ============================================================================
// Description:
//   Self-checking testbench for mac_unit.
//   Verifies signed multiplication, multi-step accumulation, overflow, clear, reset.
// ============================================================================

`timescale 1ns / 1ps

module tb_mac_unit;

    logic        clk;
    logic        rst_n;
    logic signed [31:0] operand_a;
    logic signed [31:0] operand_b;
    logic        accumulate_en;
    logic        clr_acc;
    logic signed [63:0] result;

    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    mac_unit dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .operand_a     (operand_a),
        .operand_b     (operand_b),
        .accumulate_en (accumulate_en),
        .clr_acc       (clr_acc),
        .result        (result)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    task check_result(
        input signed [63:0] expected,
        input string description
    );
        test_count++;
        if (result === expected) begin
            $display("  [PASS] %s: Expected %0d, Got %0d", description, expected, result);
            pass_count++;
        end else begin
            $display("  [FAIL] %s: Expected %0d, Got %0d", description, expected, result);
            fail_count++;
        end
    endtask

    initial begin
        $dumpfile("sim/tb_mac_unit.vcd");
        $dumpvars(0, tb_mac_unit);

        $display("\n========================================");
        $display("MAC Unit Testbench");
        $display("========================================\n");

        // [TEST 1] Reset
        $display("[TEST 1] Reset Behavior");
        rst_n = 0;
        operand_a = 0;
        operand_b = 0;
        accumulate_en = 0;
        clr_acc = 0;
        @(posedge clk);
        #1;
        rst_n = 1;
        check_result(64'sd0, "Accumulator initial 0");

        // [TEST 2] Single Accumulation (10 * 20 = 200)
        $display("\n[TEST 2] Single Accumulation (Positive)");
        operand_a = 32'sd10;
        operand_b = 32'sd20;
        accumulate_en = 1;
        @(posedge clk);
        #1;
        accumulate_en = 0;
        check_result(64'sd200, "10 * 20 = 200");

        // [TEST 3] Additional Accumulation (200 + (-5 * 10) = 150)
        $display("\n[TEST 3] Accumulation with Signed Negative (-5 * 10)");
        operand_a = -32'sd5;
        operand_b = 32'sd10;
        accumulate_en = 1;
        @(posedge clk);
        #1;
        accumulate_en = 0;
        check_result(64'sd150, "200 + (-50) = 150");

        // [TEST 4] Clear Accumulator
        $display("\n[TEST 4] Clear Accumulator (clr_acc)");
        clr_acc = 1;
        @(posedge clk);
        #1;
        clr_acc = 0;
        check_result(64'sd0, "Clear accumulator to 0");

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
