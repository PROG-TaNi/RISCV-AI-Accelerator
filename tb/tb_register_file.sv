// ============================================================================
// Register File Testbench
// ============================================================================
// Description:
//   Self-checking testbench for RISC-V register file.
//   Verifies x0 hardwiring, dual read ports, write consistency, and reset.
// ============================================================================

`timescale 1ns / 1ps

module tb_register_file;

    // Signals
    logic        clk;
    logic        rst_n;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic [4:0]  rd_addr;
    logic [31:0] write_data;
    logic        reg_write;
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;

    // Test tracking
    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    // Instantiate DUT
    register_file dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .rs1_addr   (rs1_addr),
        .rs2_addr   (rs2_addr),
        .rd_addr    (rd_addr),
        .write_data (write_data),
        .reg_write  (reg_write),
        .rs1_data   (rs1_data),
        .rs2_data   (rs2_data)
    );

    // Clock generation (10ns period)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Helper check task
    task check_value(
        input [31:0] actual,
        input [31:0] expected,
        input string description
    );
        test_count++;
        if (actual === expected) begin
            $display("  [PASS] %s: Expected 0x%h, Got 0x%h", description, expected, actual);
            pass_count++;
        end else begin
            $display("  [FAIL] %s: Expected 0x%h, Got 0x%h", description, expected, actual);
            fail_count++;
        end
    endtask

    // Helper write task
    task write_reg(
        input [4:0]  reg_num,
        input [31:0] data
    );
        rd_addr = reg_num;
        write_data = data;
        reg_write = 1;
        @(posedge clk);
        #1;
        reg_write = 0;
    endtask

    // Test sequence
    integer i;
    initial begin
        $dumpfile("sim/tb_register_file.vcd");
        $dumpvars(0, tb_register_file);

        $display("\n========================================");
        $display("Register File Testbench");
        $display("========================================\n");

        // [TEST 1] Reset Behavior
        $display("[TEST 1] Reset Behavior");
        rst_n = 0;
        rs1_addr = 0;
        rs2_addr = 0;
        rd_addr = 0;
        write_data = 0;
        reg_write = 0;
        @(posedge clk);
        #1;
        rst_n = 1;
        @(posedge clk);
        #1;
        
        check_value(rs1_data, 32'h0, "x0 initial read rs1");
        check_value(rs2_data, 32'h0, "x0 initial read rs2");

        // [TEST 2] Hardwired x0 Behavior
        $display("\n[TEST 2] Hardwired x0 Behavior");
        write_reg(5'd0, 32'hDEADBEEF);
        rs1_addr = 5'd0;
        rs2_addr = 5'd0;
        #1;
        check_value(rs1_data, 32'h00000000, "Write to x0 ignored (rs1)");
        check_value(rs2_data, 32'h00000000, "Write to x0 ignored (rs2)");

        // [TEST 3] Write and Read x1 to x31
        $display("\n[TEST 3] Write and Read All Registers (x1-x31)");
        for (i = 1; i < 32; i = i + 1) begin
            write_reg(i[4:0], 32'h10000000 + i);
        end

        for (i = 1; i < 32; i = i + 1) begin
            rs1_addr = i[4:0];
            #1;
            check_value(rs1_data, 32'h10000000 + i, $sformatf("Read x%0d", i));
        end

        // [TEST 4] Dual Read Ports
        $display("\n[TEST 4] Dual Simultaneous Read Ports");
        rs1_addr = 5'd5;
        rs2_addr = 5'd10;
        #1;
        check_value(rs1_data, 32'h10000005, "Dual read rs1=x5");
        check_value(rs2_data, 32'h1000000A, "Dual read rs2=x10");

        // [TEST 5] Write Disabled
        $display("\n[TEST 5] Write Disabled");
        rd_addr = 5'd5;
        write_data = 32'hFFFFFFFF;
        reg_write = 0;
        @(posedge clk);
        #1;
        rs1_addr = 5'd5;
        #1;
        check_value(rs1_data, 32'h10000005, "x5 unchanged when reg_write=0");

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
