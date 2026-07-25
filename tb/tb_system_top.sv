// ============================================================================
// System Top Integration Testbench
// ============================================================================
// Description:
//   Self-checking top-level SoC testbench.
//   Verifies full hardware acceleration offload flow executed by RISC-V CPU.
// ============================================================================

`timescale 1ns / 1ps

module tb_system_top;

    logic clk;
    logic rst_n;

    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    // Instantiate System Top
    system_top #(
        .IMEM_DEPTH (256),
        .DMEM_DEPTH (256)
    ) dut (
        .clk   (clk),
        .rst_n (rst_n)
    );

    // Clock Generation (10ns period)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    integer i;
    initial begin
        $dumpfile("sim/tb_system_top.vcd");
        $dumpvars(0, tb_system_top);

        $display("\n========================================");
        $display("System Top Integration Testbench");
        $display("========================================\n");

        // Set up Data Memory contents for Vector A and Vector B
        // Vector A at 0x100: [3, 4] -> dmem word 0x40 = 0x100 >> 2
        // Vector B at 0x200: [5, 6] -> dmem word 0x80 = 0x200 >> 2
        dut.dmem_inst.mem[32'h100 >> 2] = 32'sd3;
        dut.dmem_inst.mem[32'h104 >> 2] = 32'sd4;
        dut.dmem_inst.mem[32'h200 >> 2] = 32'sd5;
        dut.dmem_inst.mem[32'h204 >> 2] = 32'sd6;

        // RISC-V Program loaded into Instruction Memory:
        // 0x00: LUI  x1, 0x10000     (0x100000B7) -> x1 = 0x10000000 (Accelerator Base)
        // 0x04: ADDI x2, x0, 0x100   (0x10000113) -> x2 = 0x00000100 (ADDR_A)
        // 0x08: ADDI x3, x0, 0x200   (0x20000193) -> x3 = 0x00000200 (ADDR_B)
        // 0x0C: ADDI x4, x0, 2       (0x00200213) -> x4 = 2 (COUNT)
        // 0x10: ADDI x5, x0, 1       (0x00100293) -> x5 = 1 (START CMD)
        // 0x14: SW   x2, 4(x1)       (0x0020A223) -> Write ADDR_A register
        // 0x18: SW   x3, 8(x1)       (0x0030A423) -> Write ADDR_B register
        // 0x1C: SW   x4, 12(x1)      (0x0040A623) -> Write COUNT register
        // 0x20: SW   x5, 0(x1)       (0x0050A023) -> Write COMMAND = 1 (START)
        // 0x24: LW   x6, 16(x1)      (0x0100A303) -> Read STATUS register
        // 0x28: ANDI x7, x6, 2       (0x00237393) -> Mask done bit (status[1])
        // 0x2C: BEQ  x7, x0, -8      (0xFE038EE3) -> Poll if done == 0 (loop to 0x24)
        // 0x30: LW   x8, 20(x1)      (0x0140A403) -> Read RESULT_L register
        // 0x34: ADDI x9, x0, 0x300   (0x30000493) -> x9 = 0x00000300
        // 0x38: SW   x8, 0(x9)       (0x0084A023) -> Store final result to dmem[0x300]
        dut.imem_inst.mem[0]  = 32'h100000B7;
        dut.imem_inst.mem[1]  = 32'h10000113;
        dut.imem_inst.mem[2]  = 32'h20000193;
        dut.imem_inst.mem[3]  = 32'h00200213;
        dut.imem_inst.mem[4]  = 32'h00100293;
        dut.imem_inst.mem[5]  = 32'h0020A223;
        dut.imem_inst.mem[6]  = 32'h0030A423;
        dut.imem_inst.mem[7]  = 32'h0040A623;
        dut.imem_inst.mem[8]  = 32'h0050A023;
        dut.imem_inst.mem[9]  = 32'h0100A303;
        dut.imem_inst.mem[10] = 32'h00237393;
        dut.imem_inst.mem[11] = 32'hFE038CE3;
        dut.imem_inst.mem[12] = 32'h0140A403;
        dut.imem_inst.mem[13] = 32'h30000493;
        dut.imem_inst.mem[14] = 32'h0084A023;

        // Apply Reset
        rst_n = 0;
        @(posedge clk);
        #1;
        rst_n = 1;

        // Step simulation cycles for CPU execution
        for (i = 0; i < 40; i = i + 1) begin
            @(posedge clk);
            #1;
        end

        // Verify System-Level Execution Results
        test_count++;
        if (dut.acc_inst.reg_addr_a === 32'h00000100) begin
            $display("  [PASS] CPU configured Accelerator ADDR_A = 0x00000100");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected ADDR_A=0x100, Got 0x%h", dut.acc_inst.reg_addr_a);
            fail_count++;
        end

        test_count++;
        if (dut.acc_inst.reg_addr_b === 32'h00000200) begin
            $display("  [PASS] CPU configured Accelerator ADDR_B = 0x00000200");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected ADDR_B=0x200, Got 0x%h", dut.acc_inst.reg_addr_b);
            fail_count++;
        end

        test_count++;
        if (dut.acc_inst.reg_count === 32'd2) begin
            $display("  [PASS] CPU configured Accelerator COUNT = 2");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected COUNT=2, Got %0d", dut.acc_inst.reg_count);
            fail_count++;
        end

        test_count++;
        if (dut.cpu_inst.reg_file_inst.regs[8] === 32'd39) begin
            $display("  [PASS] CPU read RESULT_L = 39 from MAC Accelerator");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected CPU x8=39, Got %0d", dut.cpu_inst.reg_file_inst.regs[8]);
            fail_count++;
        end

        test_count++;
        if (dut.dmem_inst.mem[32'h300 >> 2] === 32'd39) begin
            $display("  [PASS] CPU stored final result 39 to Data Memory[0x300]");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected Data Memory[0x300]=39, Got %0d", dut.dmem_inst.mem[32'h300 >> 2]);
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
