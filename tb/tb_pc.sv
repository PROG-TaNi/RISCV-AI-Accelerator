// ============================================================================
// Program Counter (PC) Testbench
// ============================================================================
// Description:
//   Comprehensive testbench for the program counter module.
//   Tests reset, sequential increment, branch target loading, and word alignment.
// ============================================================================

`timescale 1ns / 1ps

module tb_pc;

    // ========================================================================
    // Signal Declarations
    // ========================================================================
    
    logic        clk;
    logic        rst_n;
    logic        branch_taken;
    logic [31:0] branch_target;
    logic [31:0] pc_out;

    // Test tracking
    integer test_count;
    integer pass_count;
    integer fail_count;

    // ========================================================================
    // DUT Instantiation
    // ========================================================================
    
    pc dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .branch_taken  (branch_taken),
        .branch_target (branch_target),
        .pc_out        (pc_out)
    );

    // ========================================================================
    // Clock Generation
    // ========================================================================
    
    initial begin
        clk = 0;
        forever #5 clk = ~clk;  // 10ns period = 100MHz clock
    end

    // ========================================================================
    // Test Helper Tasks
    // ========================================================================
    
    // Check if actual value matches expected
    task check_value(
        input [31:0] actual,
        input [31:0] expected,
        input string description
    );
        test_count++;
        if (actual === expected) begin
            $display("  [PASS] %s: Expected 0x%h, Got 0x%h", 
                     description, expected, actual);
            pass_count++;
        end else begin
            $display("  [FAIL] %s: Expected 0x%h, Got 0x%h", 
                     description, expected, actual);
            fail_count++;
        end
    endtask

    // Apply reset sequence
    task apply_reset();
        $display("\n[TEST] Applying Reset...");
        rst_n = 0;
        branch_taken = 0;
        branch_target = 32'h0;
        @(posedge clk);
        @(posedge clk);
        rst_n = 1;
        @(posedge clk);
    endtask

    // Wait for N clock cycles
    task wait_cycles(input integer n);
        repeat(n) @(posedge clk);
    endtask

    // ========================================================================
    // Test Cases
    // ========================================================================
    
    initial begin
        // Initialize signals
        clk = 0;
        rst_n = 0;
        branch_taken = 0;
        branch_target = 32'h0;
        test_count = 0;
        pass_count = 0;
        fail_count = 0;

        // VCD dump for waveform viewing
        $dumpfile("sim/tb_pc.vcd");
        $dumpvars(0, tb_pc);

        $display("\n========================================");
        $display("Program Counter (PC) Testbench");
        $display("========================================\n");

        // ====================================================================
        // Test 1: Reset Behavior
        // ====================================================================
        $display("[TEST 1] Reset Behavior");
        apply_reset();
        check_value(pc_out, 32'h00000000, "PC after reset");

        // ====================================================================
        // Test 2: Sequential Increment
        // ====================================================================
        $display("\n[TEST 2] Sequential Increment");
        check_value(pc_out, 32'h00000000, "PC initial value");
        
        @(posedge clk);
        check_value(pc_out, 32'h00000004, "PC after 1 cycle");
        
        @(posedge clk);
        check_value(pc_out, 32'h00000008, "PC after 2 cycles");
        
        @(posedge clk);
        check_value(pc_out, 32'h0000000C, "PC after 3 cycles");
        
        @(posedge clk);
        check_value(pc_out, 32'h00000010, "PC after 4 cycles");

        // ====================================================================
        // Test 3: Branch Target Loading
        // ====================================================================
        $display("\n[TEST 3] Branch Target Loading");
        
        // Load branch target 0x100
        branch_target = 32'h00000100;
        branch_taken = 1;
        @(posedge clk);
        #1;  // Small delay to sample after clock edge
        check_value(pc_out, 32'h00000100, "PC after branch to 0x100");
        branch_taken = 0;
        
        // Load branch target 0x200
        branch_target = 32'h00000200;
        branch_taken = 1;
        @(posedge clk);
        #1;  // Small delay to sample after clock edge
        check_value(pc_out, 32'h00000200, "PC after branch to 0x200");
        branch_taken = 0;

        // Continue sequential increment from 0x200
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00000204, "PC increment after branch");

        // ====================================================================
        // Test 4: Word Alignment Enforcement
        // ====================================================================
        $display("\n[TEST 4] Word Alignment Enforcement");
        
        // Try misaligned branch target (should be forced to align)
        branch_target = 32'h00000103;  // Unaligned address
        branch_taken = 1;
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00000100, "PC aligned from 0x103");
        branch_taken = 0;
        
        branch_target = 32'h00000206;  // Unaligned address
        branch_taken = 1;
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00000204, "PC aligned from 0x206");
        branch_taken = 0;
        
        branch_target = 32'h0000030F;  // Unaligned address
        branch_taken = 1;
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h0000030C, "PC aligned from 0x30F");
        branch_taken = 0;

        // ====================================================================
        // Test 5: Sequential Increment After Multiple Branches
        // ====================================================================
        $display("\n[TEST 5] Sequential After Branches");
        
        branch_target = 32'h00001000;
        branch_taken = 1;
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00001000, "PC branch to 0x1000");
        branch_taken = 0;
        
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00001004, "PC increment 1");
        
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00001008, "PC increment 2");
        
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h0000100C, "PC increment 3");

        // ====================================================================
        // Test 6: Reset During Operation
        // ====================================================================
        $display("\n[TEST 6] Reset During Operation");
        
        // PC should be at 0x1010 now
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00001010, "PC before reset");
        
        // Apply reset
        rst_n = 0;
        @(posedge clk);
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00000000, "PC after reset during operation");
        rst_n = 1;
        @(posedge clk);

        // ====================================================================
        // Test 7: Boundary Conditions
        // ====================================================================
        $display("\n[TEST 7] Boundary Conditions");
        
        // Jump to maximum address (near end of address space)
        branch_target = 32'hFFFFFFFC;  // Max word-aligned address
        branch_taken = 1;
        @(posedge clk);
        #1;
        check_value(pc_out, 32'hFFFFFFFC, "PC at max address");
        branch_taken = 0;
        
        // Increment (will wrap around)
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00000000, "PC wrap around");

        // ====================================================================
        // Test 8: Rapid Branch Sequence
        // ====================================================================
        $display("\n[TEST 8] Rapid Branch Sequence");
        
        branch_target = 32'h00000400;
        branch_taken = 1;
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00000400, "Branch 1");
        
        branch_target = 32'h00000800;
        // branch_taken still 1
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00000800, "Branch 2 consecutive");
        
        branch_target = 32'h00000C00;
        // branch_taken still 1
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00000C00, "Branch 3 consecutive");
        
        branch_taken = 0;
        @(posedge clk);
        #1;
        check_value(pc_out, 32'h00000C04, "Resume increment");

        // ====================================================================
        // Test 9: Word Alignment Check for All PC Values
        // ====================================================================
        $display("\n[TEST 9] Word Alignment Verification");
        
        apply_reset();
        
        // Run for 20 cycles and verify alignment each cycle
        for (int i = 0; i < 20; i++) begin
            if (pc_out[1:0] !== 2'b00) begin
                $display("  [FAIL] PC not word-aligned at cycle %0d: 0x%h", i, pc_out);
                fail_count++;
                test_count++;
            end
            @(posedge clk);
        end
        $display("  [PASS] All PC values word-aligned over 20 cycles");
        pass_count++;
        test_count++;

        // ====================================================================
        // Test Summary
        // ====================================================================
        wait_cycles(2);
        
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

    // ========================================================================
    // Timeout Watchdog
    // ========================================================================
    
    initial begin
        #100000;  // 100us timeout
        $display("\n[ERROR] Testbench timeout!");
        $finish;
    end

endmodule

// ============================================================================
// End of PC Testbench
// ============================================================================
