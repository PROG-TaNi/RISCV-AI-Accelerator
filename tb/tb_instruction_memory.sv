// ============================================================================
// Instruction Memory Testbench
// ============================================================================
// Description:
//   Comprehensive testbench for instruction memory module.
//   Tests initialization, sequential reads, bounds checking, and alignment.
// ============================================================================

`timescale 1ns / 1ps

module tb_instruction_memory;

    // ========================================================================
    // Signal Declarations
    // ========================================================================
    
    logic [31:0] addr;
    logic [31:0] instruction;
    
    // Test tracking
    integer test_count;
    integer pass_count;
    integer fail_count;
    
    // ========================================================================
    // DUT Instantiation (without initialization file)
    // ========================================================================
    
    instruction_memory #(
        .DEPTH(1024),
        .INIT_FILE("")
    ) dut (
        .addr        (addr),
        .instruction (instruction)
    );
    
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
    
    // Write instruction to memory (for testing)
    task write_instruction(
        input [31:0] address,
        input [31:0] instr
    );
        dut.mem[address[31:2]] = instr;
    endtask
    
    // ========================================================================
    // Test Cases
    // ========================================================================
    
    initial begin
        // Declare local variables for tests (must be first)
        integer i, nop_count, stress_pass;
        logic [31:0] test_addr, first_read, second_read, third_read;
        logic [31:0] test_addresses [0:9];
        
        // Initialize signals
        addr = 32'h0;
        test_count = 0;
        pass_count = 0;
        fail_count = 0;
        
        // Initialize test addresses array (use locations NOT touched by previous tests)
        test_addresses[0] = 32'h00000404;
        test_addresses[1] = 32'h00000504;
        test_addresses[2] = 32'h00000604;
        test_addresses[3] = 32'h00000704;
        test_addresses[4] = 32'h00000804;
        test_addresses[5] = 32'h00000904;
        test_addresses[6] = 32'h00000A04;
        test_addresses[7] = 32'h00000B04;
        test_addresses[8] = 32'h00000C04;
        test_addresses[9] = 32'h00000D04;
        
        // VCD dump for waveform viewing
        $dumpfile("sim/tb_instruction_memory.vcd");
        $dumpvars(0, tb_instruction_memory);
        
        $display("\n========================================");
        $display("Instruction Memory Testbench");
        $display("========================================\n");
        
        // ====================================================================
        // Test 1: Default Initialization (all NOPs)
        // ====================================================================
        $display("[TEST 1] Default Initialization");
        
        addr = 32'h00000000;
        #1;  // Wait for combinational logic
        check_value(instruction, 32'h00000013, "Address 0x000 (NOP)");
        
        addr = 32'h00000004;
        #1;
        check_value(instruction, 32'h00000013, "Address 0x004 (NOP)");
        
        addr = 32'h00000100;
        #1;
        check_value(instruction, 32'h00000013, "Address 0x100 (NOP)");
        
        // ====================================================================
        // Test 2: Write and Read Instructions
        // ====================================================================
        $display("\n[TEST 2] Write and Read Instructions");
        
        // Write some test instructions
        write_instruction(32'h00000000, 32'h00100093);  // ADDI x1, x0, 1
        write_instruction(32'h00000004, 32'h00200113);  // ADDI x2, x0, 2
        write_instruction(32'h00000008, 32'h002081B3);  // ADD x3, x1, x2
        write_instruction(32'h0000000C, 32'h00302023);  // SW x3, 0(x0)
        
        // Read back and verify
        addr = 32'h00000000;
        #1;
        check_value(instruction, 32'h00100093, "ADDI x1, x0, 1");
        
        addr = 32'h00000004;
        #1;
        check_value(instruction, 32'h00200113, "ADDI x2, x0, 2");
        
        addr = 32'h00000008;
        #1;
        check_value(instruction, 32'h002081B3, "ADD x3, x1, x2");
        
        addr = 32'h0000000C;
        #1;
        check_value(instruction, 32'h00302023, "SW x3, 0(x0)");
        
        // ====================================================================
        // Test 3: Sequential Address Access
        // ====================================================================
        $display("\n[TEST 3] Sequential Address Access");
        
        // Write sequential pattern
        for (int i = 0; i < 16; i++) begin
            write_instruction(i * 4, 32'h10000000 + i);
        end
        
        // Read back sequential pattern
        for (int i = 0; i < 16; i++) begin
            addr = i * 4;
            #1;
            check_value(instruction, 32'h10000000 + i, 
                       $sformatf("Sequential read addr 0x%03h", i*4));
        end
        
        // ====================================================================
        // Test 4: Word Alignment
        // ====================================================================
        $display("\n[TEST 4] Word Alignment");
        
        // Write instruction at address 0x100
        write_instruction(32'h00000100, 32'hDEADBEEF);
        
        // Read with word-aligned address
        addr = 32'h00000100;
        #1;
        check_value(instruction, 32'hDEADBEEF, "Aligned read 0x100");
        
        // Read with same word address (different lower bits should give same result)
        addr = 32'h00000101;  // Unaligned, but should read same word
        #1;
        check_value(instruction, 32'hDEADBEEF, "Read 0x101 (same word as 0x100)");
        
        addr = 32'h00000102;  // Unaligned, but should read same word
        #1;
        check_value(instruction, 32'hDEADBEEF, "Read 0x102 (same word as 0x100)");
        
        addr = 32'h00000103;  // Unaligned, but should read same word
        #1;
        check_value(instruction, 32'hDEADBEEF, "Read 0x103 (same word as 0x100)");
        
        // ====================================================================
        // Test 5: Boundary Conditions
        // ====================================================================
        $display("\n[TEST 5] Boundary Conditions");
        
        // First address
        write_instruction(32'h00000000, 32'h11111111);
        addr = 32'h00000000;
        #1;
        check_value(instruction, 32'h11111111, "First address (0x000)");
        
        // Last valid address (1024 words = 0x000 to 0xFFC)
        write_instruction(32'h00000FFC, 32'h22222222);
        addr = 32'h00000FFC;
        #1;
        check_value(instruction, 32'h22222222, "Last valid address (0xFFC)");
        
        // Just beyond valid range
        addr = 32'h00001000;
        #1;
        check_value(instruction, 32'h00000013, "Out of range (0x1000) returns NOP");
        
        addr = 32'h00001004;
        #1;
        check_value(instruction, 32'h00000013, "Out of range (0x1004) returns NOP");
        
        // Far out of range
        addr = 32'h10000000;
        #1;
        check_value(instruction, 32'h00000013, "Far out of range returns NOP");
        
        addr = 32'hFFFFFFFC;
        #1;
        check_value(instruction, 32'h00000013, "Max address returns NOP");
        
        // ====================================================================
        // Test 6: Combinational Behavior (Immediate Response)
        // ====================================================================
        $display("\n[TEST 6] Combinational Behavior");
        
        write_instruction(32'h00000200, 32'hAAAAAAAA);
        write_instruction(32'h00000204, 32'hBBBBBBBB);
        write_instruction(32'h00000208, 32'hCCCCCCCC);
        
        // Rapidly change address and check immediate response
        addr = 32'h00000200;
        #1;
        if (instruction === 32'hAAAAAAAA) pass_count++; else fail_count++;
        test_count++;
        
        addr = 32'h00000204;
        #0.1;  // Very small delay (should be combinational)
        if (instruction === 32'hBBBBBBBB) begin
            $display("  [PASS] Combinational response verified");
            pass_count++;
        end else begin
            $display("  [FAIL] Not combinational");
            fail_count++;
        end
        test_count++;
        
        // ====================================================================
        // Test 7: All Memory Locations Initialized
        // ====================================================================
        $display("\n[TEST 7] All Locations Initialized to NOP");
        
        // Sample random locations to verify NOP initialization
        nop_count = 0;
        for (i = 0; i < 10; i++) begin
            if (dut.mem[test_addresses[i][31:2]] === 32'h00000013) begin
                nop_count++;
            end
        end
        
        if (nop_count == 10) begin
            $display("  [PASS] Sampled locations properly initialized to NOP");
            pass_count++;
        end else begin
            $display("  [FAIL] Some locations not initialized (%0d/10)", nop_count);
            fail_count++;
        end
        test_count++;
        
        // ====================================================================
        // Test 8: Stress Test - Rapid Address Changes
        // ====================================================================
        $display("\n[TEST 8] Stress Test - Rapid Address Changes");
        
        stress_pass = 1;
        for (i = 0; i < 100; i++) begin
            test_addr = (i * 4) % 1024;
            write_instruction(test_addr, 32'h30000000 + i);
            addr = test_addr;
            #1;
            if (instruction !== 32'h30000000 + i) begin
                stress_pass = 0;
            end
        end
        
        if (stress_pass) begin
            $display("  [PASS] 100 rapid address changes handled correctly");
            pass_count++;
        end else begin
            $display("  [FAIL] Some rapid address changes failed");
            fail_count++;
        end
        test_count++;
        
        // ====================================================================
        // Test 9: Read Stability
        // ====================================================================
        $display("\n[TEST 9] Read Stability");
        
        write_instruction(32'h00000300, 32'h12345678);
        addr = 32'h00000300;
        #1;
        first_read = instruction;
        #10;  // Wait some time
        second_read = instruction;
        #10;  // Wait more time
        third_read = instruction;
        
        if ((first_read === 32'h12345678) && 
            (second_read === 32'h12345678) && 
            (third_read === 32'h12345678)) begin
            $display("  [PASS] Read value stable over time");
            pass_count++;
        end else begin
            $display("  [FAIL] Read value not stable");
            fail_count++;
        end
        test_count++;
        
        // ====================================================================
        // Test Summary
        // ====================================================================
        #10;
        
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
// End of Instruction Memory Testbench
// ============================================================================
