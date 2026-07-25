// ============================================================================
// RISC-V Core Testbench
// ============================================================================
// Description:
//   Integrated self-checking testbench for riscv_core connected to instruction
//   and data memory modules.
// ============================================================================

`timescale 1ns / 1ps

module tb_riscv_core;

    logic        clk;
    logic        rst_n;
    logic [31:0] instr_addr;
    logic [31:0] instruction;
    logic [31:0] data_addr;
    logic [31:0] data_write_data;
    logic [31:0] data_read_data;
    logic        data_mem_write;
    logic        data_mem_read;
    logic [1:0]  data_mem_size;

    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    // Instantiate CPU Core
    riscv_core core_inst (
        .clk             (clk),
        .rst_n           (rst_n),
        .instr_addr      (instr_addr),
        .instruction     (instruction),
        .data_addr       (data_addr),
        .data_write_data (data_write_data),
        .data_read_data  (data_read_data),
        .data_mem_write  (data_mem_write),
        .data_mem_read   (data_mem_read),
        .data_mem_size   (data_mem_size)
    );

    // Instantiate Instruction Memory
    instruction_memory #(
        .DEPTH(256)
    ) imem_inst (
        .addr        (instr_addr),
        .instruction (instruction)
    );

    // Instantiate Data Memory
    data_memory #(
        .DEPTH(256)
    ) dmem_inst (
        .clk        (clk),
        .rst_n      (rst_n),
        .addr       (data_addr),
        .write_data (data_write_data),
        .mem_write  (data_mem_write),
        .mem_read   (data_mem_read),
        .mem_size   (data_mem_size),
        .read_data  (data_read_data)
    );

    // Clock Generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    integer i;
    initial begin
        $dumpfile("sim/tb_riscv_core.vcd");
        $dumpvars(0, tb_riscv_core);

        $display("\n========================================");
        $display("RISC-V Core Integration Testbench");
        $display("========================================\n");

        // Load test program into imem
        // 0x00: ADDI x1, x0, 10  (0x00A00093) -> x1 = 10
        // 0x04: ADDI x2, x0, 20  (0x01400113) -> x2 = 20
        // 0x08: ADD  x3, x1, x2  (0x002081B3) -> x3 = 30
        // 0x0C: SW   x3, 0(x0)   (0x00302023) -> mem[0] = 30
        // 0x10: LW   x4, 0(x0)   (0x00002203) -> x4 = 30
        // 0x14: BEQ  x3, x4, +8  (0x00418463) -> pc = 0x1C (skips NOP at 0x18)
        // 0x18: ADDI x5, x0, 99  (0x06300293) -> (Skipped)
        // 0x1C: ADDI x5, x0, 42  (0x02A00293) -> x5 = 42
        imem_inst.mem[0] = 32'h00A00093;
        imem_inst.mem[1] = 32'h01400113;
        imem_inst.mem[2] = 32'h002081B3;
        imem_inst.mem[3] = 32'h00302023;
        imem_inst.mem[4] = 32'h00002203;
        imem_inst.mem[5] = 32'h00418463;
        imem_inst.mem[6] = 32'h06300293;
        imem_inst.mem[7] = 32'h02A00293;

        // Apply Reset
        rst_n = 0;
        @(posedge clk);
        #1;
        rst_n = 1;

        // Step 10 clock cycles for execution
        for (i = 0; i < 10; i = i + 1) begin
            @(posedge clk);
            #1;
        end

        // Verify registers & data memory
        test_count++;
        if (core_inst.reg_file_inst.regs[1] === 32'd10) begin
            $display("  [PASS] x1 = 10 (ADDI x1, x0, 10)");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected x1=10, Got %0d", core_inst.reg_file_inst.regs[1]);
            fail_count++;
        end

        test_count++;
        if (core_inst.reg_file_inst.regs[2] === 32'd20) begin
            $display("  [PASS] x2 = 20 (ADDI x2, x0, 20)");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected x2=20, Got %0d", core_inst.reg_file_inst.regs[2]);
            fail_count++;
        end

        test_count++;
        if (core_inst.reg_file_inst.regs[3] === 32'd30) begin
            $display("  [PASS] x3 = 30 (ADD x3, x1, x2)");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected x3=30, Got %0d", core_inst.reg_file_inst.regs[3]);
            fail_count++;
        end

        test_count++;
        if (dmem_inst.mem[0] === 32'd30) begin
            $display("  [PASS] Data Memory[0] = 30 (SW x3, 0(x0))");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected Mem[0]=30, Got %0d", dmem_inst.mem[0]);
            fail_count++;
        end

        test_count++;
        if (core_inst.reg_file_inst.regs[4] === 32'd30) begin
            $display("  [PASS] x4 = 30 (LW x4, 0(x0))");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected x4=30, Got %0d", core_inst.reg_file_inst.regs[4]);
            fail_count++;
        end

        test_count++;
        if (core_inst.reg_file_inst.regs[5] === 32'd42) begin
            $display("  [PASS] x5 = 42 (BEQ branch taken, skipped x5=99 instruction)");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected x5=42, Got %0d", core_inst.reg_file_inst.regs[5]);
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
