// ============================================================================
// MAC FSM Testbench
// ============================================================================
// Description:
//   Self-checking testbench for mac_fsm module.
// ============================================================================

`timescale 1ns / 1ps

module tb_mac_fsm;

    logic        clk;
    logic        rst_n;
    logic        start;
    logic [31:0] base_addr_a;
    logic [31:0] base_addr_b;
    logic [31:0] count;

    logic        busy;
    logic        done;
    logic        mem_read;
    logic [31:0] mem_addr;
    logic [31:0] mem_rdata;

    logic signed [31:0] op_a;
    logic signed [31:0] op_b;
    logic        accumulate_en;
    logic        clr_acc;

    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    mac_fsm dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .start         (start),
        .base_addr_a   (base_addr_a),
        .base_addr_b   (base_addr_b),
        .count         (count),
        .busy          (busy),
        .done          (done),
        .mem_read      (mem_read),
        .mem_addr      (mem_addr),
        .mem_rdata     (mem_rdata),
        .op_a          (op_a),
        .op_b          (op_b),
        .accumulate_en (accumulate_en),
        .clr_acc       (clr_acc)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Mock Memory Response
    always @(*) begin
        if (mem_addr == 32'h00000100) mem_rdata = 32'sd5;        // A[0]
        else if (mem_addr == 32'h00000200) mem_rdata = 32'sd10;  // B[0]
        else if (mem_addr == 32'h00000104) mem_rdata = 32'sd3;   // A[1]
        else if (mem_addr == 32'h00000204) mem_rdata = 32'sd4;   // B[1]
        else mem_rdata = 32'd0;
    end

    initial begin
        $dumpfile("sim/tb_mac_fsm.vcd");
        $dumpvars(0, tb_mac_fsm);

        $display("\n========================================");
        $display("MAC FSM Testbench");
        $display("========================================\n");

        // Reset
        rst_n = 0;
        start = 0;
        base_addr_a = 32'h00000100;
        base_addr_b = 32'h00000200;
        count = 32'd2;
        @(posedge clk);
        #1;
        rst_n = 1;

        // [TEST 1] IDLE State
        test_count++;
        if (!busy && !done) begin
            $display("  [PASS] Initial IDLE state (busy=0, done=0)");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected IDLE state");
            fail_count++;
        end

        // [TEST 2] Start 2-element Dot Product
        $display("\n[TEST 2] Start 2-element Dot Product");
        start = 1;
        @(posedge clk);
        #1;
        start = 0;

        // Wait for DONE
        while (!done) begin
            @(posedge clk);
            #1;
        end

        test_count++;
        if (done && !busy) begin
            $display("  [PASS] Transitioned to DONE state (done=1, busy=0)");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected DONE state");
            fail_count++;
        end

        // [TEST 3] Zero Count Edge Case
        $display("\n[TEST 3] Zero Count Edge Case");
        count = 32'd0;
        start = 1;
        @(posedge clk);
        #1;
        start = 0;

        test_count++;
        if (done) begin
            $display("  [PASS] Zero count immediately transitions to DONE");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected immediate DONE for count=0");
            fail_count++;
        end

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
