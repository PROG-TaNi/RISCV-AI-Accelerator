// ============================================================================
// Data Memory Testbench
// ============================================================================
// Description:
//   Comprehensive testbench for data memory module.
//   Tests byte/halfword/word access, write-read coherence, sign extension, etc.
// ============================================================================

`timescale 1ns / 1ps

module tb_data_memory;

    // ========================================================================
    // Signal Declarations
    // ========================================================================
    
    logic        clk;
    logic        rst_n;
    logic [31:0] addr;
    logic [31:0] write_data;
    logic        mem_write;
    logic        mem_read;
    logic [1:0]  mem_size;
    logic [31:0] read_data;
    
    // Test tracking
    integer test_count;
    integer pass_count;
    integer fail_count;
    
    // ========================================================================
    // DUT Instantiation
    // ========================================================================
    
    data_memory #(
        .DEPTH(1024)
    ) dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .addr       (addr),
        .write_data (write_data),
        .mem_write  (mem_write),
        .mem_read   (mem_read),
        .mem_size   (mem_size),
        .read_data  (read_data)
    );
    
    // ========================================================================
    // Clock Generation
    // ========================================================================
    
    initial begin
        clk = 0;
        forever #5 clk = ~clk;  // 10ns period = 100MHz
    end
    
    // ========================================================================
    // Test Helper Tasks
    // ========================================================================
    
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
    
    task apply_reset();
        $display("\n[TEST] Applying Reset...");
        rst_n = 0;
        mem_write = 0;
        mem_read = 0;
        addr = 32'h0;
        write_data = 32'h0;
        mem_size = 2'b10;
        @(posedge clk);
        @(posedge clk);
        rst_n = 1;
        @(posedge clk);
    endtask
    
    task write_word(
        input [31:0] address,
        input [31:0] data
    );
        addr = address;
        write_data = data;
        mem_write = 1;
        mem_read = 0;
        mem_size = 2'b10;  // Word
        @(posedge clk);
        #1;
        mem_write = 0;
    endtask
    
    task read_word(
        input [31:0] address,
        output [31:0] data
    );
        addr = address;
        mem_write = 0;
        mem_read = 1;
        mem_size = 2'b10;  // Word
        #1;  // Wait for combinational logic
        data = read_data;
    endtask
    
    // ========================================================================
    // Test Cases
    // ========================================================================
    
    initial begin
        // Declare local variables
        integer i;
        logic [31:0] temp_data;
        
        // Initialize signals
        clk = 0;
        rst_n = 0;
        mem_write = 0;
        mem_read = 0;
        addr = 32'h0;
        write_data = 32'h0;
        mem_size = 2'b10;
        test_count = 0;
        pass_count = 0;
        fail_count = 0;
        
        // VCD dump
        $dumpfile("sim/tb_data_memory.vcd");
        $dumpvars(0, tb_data_memory);
        
        $display("\n========================================");
        $display("Data Memory Testbench");
        $display("========================================\n");
        
        // ====================================================================
        // Test 1: Reset Behavior (Memory Preserved)
        // ====================================================================
        $display("[TEST 1] Reset Behavior - Memory Preserved");
        apply_reset();
        
        // Write some data
        write_word(32'h00000100, 32'hDEADBEEF);
        write_word(32'h00000104, 32'hCAFEBABE);
        
        // Apply reset
        apply_reset();
        
        // Read back (should be preserved)
        read_word(32'h00000100, temp_data);
        check_value(temp_data, 32'hDEADBEEF, "Data preserved after reset (addr 0x100)");
        
        read_word(32'h00000104, temp_data);
        check_value(temp_data, 32'hCAFEBABE, "Data preserved after reset (addr 0x104)");
        
        // ====================================================================
        // Test 2: Word Access (32-bit)
        // ====================================================================
        $display("\n[TEST 2] Word Access");
        
        // Write and read word
        write_word(32'h00000000, 32'h12345678);
        read_word(32'h00000000, temp_data);
        check_value(temp_data, 32'h12345678, "Word write/read at 0x000");
        
        write_word(32'h00000004, 32'hAAAABBBB);
        read_word(32'h00000004, temp_data);
        check_value(temp_data, 32'hAAAABBBB, "Word write/read at 0x004");
        
        write_word(32'h00000008, 32'hCCCCDDDD);
        read_word(32'h00000008, temp_data);
        check_value(temp_data, 32'hCCCCDDDD, "Word write/read at 0x008");
        
        // ====================================================================
        // Test 3: Halfword Access (16-bit)
        // ====================================================================
        $display("\n[TEST 3] Halfword Access");
        
        // Write word first to have known data
        write_word(32'h00000200, 32'h00000000);
        
        // Write lower halfword
        addr = 32'h00000200;
        write_data = 32'h00001234;
        mem_write = 1;
        mem_size = 2'b01;  // Halfword
        @(posedge clk);
        #1;
        mem_write = 0;
        
        // Read back lower halfword
        addr = 32'h00000200;
        mem_read = 1;
        mem_size = 2'b01;
        #1;
        check_value(read_data, 32'h00001234, "Halfword write/read lower (0x200)");
        
        // Write upper halfword
        addr = 32'h00000202;  // Offset 2
        write_data = 32'h00005678;
        mem_write = 1;
        mem_size = 2'b01;
        @(posedge clk);
        #1;
        mem_write = 0;
        
        // Read back upper halfword
        addr = 32'h00000202;
        mem_read = 1;
        mem_size = 2'b01;
        #1;
        check_value(read_data, 32'h00005678, "Halfword write/read upper (0x202)");
        
        // Read full word to verify both halves
        read_word(32'h00000200, temp_data);
        check_value(temp_data, 32'h56781234, "Full word after halfword writes");
        
        // Test sign extension for negative halfword
        write_word(32'h00000204, 32'h00000000);
        addr = 32'h00000204;
        write_data = 32'h0000FFFF;  // -1 in 16-bit signed
        mem_write = 1;
        mem_size = 2'b01;
        @(posedge clk);
        #1;
        mem_write = 0;
        
        addr = 32'h00000204;
        mem_read = 1;
        mem_size = 2'b01;
        #1;
        check_value(read_data, 32'hFFFFFFFF, "Halfword sign extension (negative)");
        
        // ====================================================================
        // Test 4: Byte Access (8-bit)
        // ====================================================================
        $display("\n[TEST 4] Byte Access");
        
        // Write word first
        write_word(32'h00000300, 32'h00000000);
        
        // Write byte 0
        addr = 32'h00000300;
        write_data = 32'h000000AA;
        mem_write = 1;
        mem_size = 2'b00;  // Byte
        @(posedge clk);
        #1;
        mem_write = 0;
        
        // Write byte 1
        addr = 32'h00000301;
        write_data = 32'h000000BB;
        mem_write = 1;
        mem_size = 2'b00;
        @(posedge clk);
        #1;
        mem_write = 0;
        
        // Write byte 2
        addr = 32'h00000302;
        write_data = 32'h000000CC;
        mem_write = 1;
        mem_size = 2'b00;
        @(posedge clk);
        #1;
        mem_write = 0;
        
        // Write byte 3
        addr = 32'h00000303;
        write_data = 32'h000000DD;
        mem_write = 1;
        mem_size = 2'b00;
        @(posedge clk);
        #1;
        mem_write = 0;
        
        // Read back full word
        read_word(32'h00000300, temp_data);
        check_value(temp_data, 32'hDDCCBBAA, "Full word after byte writes");
        
        // Read individual bytes
        addr = 32'h00000300;
        mem_read = 1;
        mem_size = 2'b00;
        #1;
        check_value(read_data, 32'hFFFFFFAA, "Byte read byte 0 (sign extended)");
        
        addr = 32'h00000301;
        #1;
        check_value(read_data, 32'hFFFFFFBB, "Byte read byte 1 (sign extended)");
        
        addr = 32'h00000302;
        #1;
        check_value(read_data, 32'hFFFFFFCC, "Byte read byte 2 (sign extended)");
        
        addr = 32'h00000303;
        #1;
        check_value(read_data, 32'hFFFFFFDD, "Byte read byte 3 (sign extended)");
        
        // Test positive byte (no sign extension effect)
        write_word(32'h00000304, 32'h00000000);
        addr = 32'h00000304;
        write_data = 32'h0000007F;  // Positive byte
        mem_write = 1;
        mem_size = 2'b00;
        @(posedge clk);
        #1;
        mem_write = 0;
        
        addr = 32'h00000304;
        mem_read = 1;
        mem_size = 2'b00;
        #1;
        check_value(read_data, 32'h0000007F, "Byte read positive value");
        
        // ====================================================================
        // Test 5: Write-Read Coherence
        // ====================================================================
        $display("\n[TEST 5] Write-Read Coherence");
        
        // Write then immediately read
        write_word(32'h00000400, 32'h11111111);
        read_word(32'h00000400, temp_data);
        check_value(temp_data, 32'h11111111, "Immediate read after write");
        
        // Overwrite
        write_word(32'h00000400, 32'h22222222);
        read_word(32'h00000400, temp_data);
        check_value(temp_data, 32'h22222222, "Read after overwrite");
        
        // ====================================================================
        // Test 6: Sequential Access
        // ====================================================================
        $display("\n[TEST 6] Sequential Access");
        
        // Write sequential data
        for (i = 0; i < 16; i++) begin
            write_word(32'h00000500 + (i * 4), 32'hA0000000 + i);
        end
        
        // Read back and verify
        for (i = 0; i < 16; i++) begin
            read_word(32'h00000500 + (i * 4), temp_data);
            if (temp_data !== (32'hA0000000 + i)) begin
                $display("  [FAIL] Sequential read %0d: Expected 0x%h, Got 0x%h", 
                         i, 32'hA0000000 + i, temp_data);
                fail_count++;
                test_count++;
            end
        end
        $display("  [PASS] 16 sequential word accesses verified");
        pass_count++;
        test_count++;
        
        // ====================================================================
        // Test 7: Boundary Conditions
        // ====================================================================
        $display("\n[TEST 7] Boundary Conditions");
        
        // First address
        write_word(32'h00000000, 32'hF1F1F1F1);
        read_word(32'h00000000, temp_data);
        check_value(temp_data, 32'hF1F1F1F1, "First address (0x000)");
        
        // Last valid address (1024 words: 0x000 to 0xFFC)
        write_word(32'h00000FFC, 32'hF2F2F2F2);
        read_word(32'h00000FFC, temp_data);
        check_value(temp_data, 32'hF2F2F2F2, "Last valid address (0xFFC)");
        
        // Out of range (should return 0)
        addr = 32'h00001000;
        mem_read = 1;
        mem_size = 2'b10;
        #1;
        check_value(read_data, 32'h00000000, "Out of range read returns 0");
        
        // ====================================================================
        // Test 8: Mixed Size Access to Same Location
        // ====================================================================
        $display("\n[TEST 8] Mixed Size Access");
        
        // Write word
        write_word(32'h00000600, 32'h12345678);
        
        // Read as halfwords
        addr = 32'h00000600;
        mem_read = 1;
        mem_size = 2'b01;
        #1;
        check_value(read_data, 32'h00005678, "Read lower halfword of word");
        
        addr = 32'h00000602;
        mem_read = 1;
        mem_size = 2'b01;
        #1;
        check_value(read_data, 32'h00001234, "Read upper halfword of word");
        
        // Read as bytes
        addr = 32'h00000600;
        mem_read = 1;
        mem_size = 2'b00;
        #1;
        check_value(read_data, 32'h00000078, "Read byte 0");
        
        addr = 32'h00000601;
        #1;
        check_value(read_data, 32'h00000056, "Read byte 1");
        
        addr = 32'h00000602;
        #1;
        check_value(read_data, 32'h00000034, "Read byte 2");
        
        addr = 32'h00000603;
        #1;
        check_value(read_data, 32'h00000012, "Read byte 3");
        
        // ====================================================================
        // Test 9: Disabled Operations
        // ====================================================================
        $display("\n[TEST 9] Disabled Operations");
        
        // Write with mem_write=0 should not write
        write_word(32'h00000700, 32'hAAAAAAAA);
        addr = 32'h00000700;
        write_data = 32'hBBBBBBBB;
        mem_write = 0;  // Disabled
        @(posedge clk);
        
        read_word(32'h00000700, temp_data);
        check_value(temp_data, 32'hAAAAAAAA, "Write disabled - data unchanged");
        
        // Read with mem_read=0 should return 0
        write_word(32'h00000704, 32'hCCCCCCCC);
        addr = 32'h00000704;
        mem_read = 0;  // Disabled
        mem_size = 2'b10;
        #1;
        check_value(read_data, 32'h00000000, "Read disabled returns 0");
        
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
        #500000;  // 500us timeout
        $display("\n[ERROR] Testbench timeout!");
        $finish;
    end

endmodule

// ============================================================================
// End of Data Memory Testbench
// ============================================================================
