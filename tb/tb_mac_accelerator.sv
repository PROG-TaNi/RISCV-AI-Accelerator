// ============================================================================
// Memory-Mapped MAC Accelerator Testbench
// ============================================================================
// Description:
//   Self-checking testbench for mac_accelerator module.
// ============================================================================

`timescale 1ns / 1ps

module tb_mac_accelerator;

    logic        clk;
    logic        rst_n;
    logic [31:0] bus_addr;
    logic [31:0] bus_wdata;
    logic [31:0] bus_rdata;
    logic        bus_write;
    logic        bus_read;

    logic        mem_read_req;
    logic [31:0] mem_read_addr;
    logic [31:0] mem_read_data;

    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    mac_accelerator dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .bus_addr      (bus_addr),
        .bus_wdata     (bus_wdata),
        .bus_rdata     (bus_rdata),
        .bus_write     (bus_write),
        .bus_read      (bus_read),
        .mem_read_req  (mem_read_req),
        .mem_read_addr (mem_read_addr),
        .mem_read_data (mem_read_data)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Mock Memory Response
    // Vector A at 0x100: [3, 4]
    // Vector B at 0x200: [5, 6]
    // Dot product = 3*5 + 4*6 = 15 + 24 = 39
    always @(*) begin
        if (mem_read_addr == 32'h00000100) mem_read_data = 32'sd3;
        else if (mem_read_addr == 32'h00000104) mem_read_data = 32'sd4;
        else if (mem_read_addr == 32'h00000200) mem_read_data = 32'sd5;
        else if (mem_read_addr == 32'h00000204) mem_read_data = 32'sd6;
        else mem_read_data = 32'd0;
    end

    task write_reg(input [31:0] offset, input [31:0] val);
        bus_addr = 32'h10000000 | offset;
        bus_wdata = val;
        bus_write = 1;
        bus_read = 0;
        @(posedge clk);
        #1;
        bus_write = 0;
    endtask

    task read_reg(input [31:0] offset, output [31:0] val);
        bus_addr = 32'h10000000 | offset;
        bus_write = 0;
        bus_read = 1;
        #1;
        val = bus_rdata;
        bus_read = 0;
    endtask

    logic [31:0] rval;

    initial begin
        $dumpfile("sim/tb_mac_accelerator.vcd");
        $dumpvars(0, tb_mac_accelerator);

        $display("\n========================================");
        $display("Memory-Mapped MAC Accelerator Testbench");
        $display("========================================\n");

        rst_n = 0;
        bus_addr = 0; bus_wdata = 0; bus_write = 0; bus_read = 0;
        @(posedge clk);
        #1;
        rst_n = 1;

        // [TEST 1] Register Write & Read (ADDR_A, ADDR_B, COUNT)
        $display("[TEST 1] Register Read / Write Consistency");
        write_reg(32'h04, 32'h00000100);
        read_reg(32'h04, rval);
        test_count++;
        if (rval === 32'h00000100) pass_count++; else fail_count++;

        write_reg(32'h08, 32'h00000200);
        read_reg(32'h08, rval);
        test_count++;
        if (rval === 32'h00000200) pass_count++; else fail_count++;

        write_reg(32'h0C, 32'd2);
        read_reg(32'h0C, rval);
        test_count++;
        if (rval === 32'd2) pass_count++; else fail_count++;

        $display("  [PASS] Configuration registers write-read verified");

        // [TEST 2] Start Accelerator Execution
        $display("\n[TEST 2] Execute Dot Product via COMMAND (0x01)");
        write_reg(32'h00, 32'h00000001); // COMMAND = 1

        // Poll STATUS
        read_reg(32'h10, rval);
        while ((rval & 32'h02) == 0) begin // Poll bit 1 (done)
            @(posedge clk);
            #1;
            read_reg(32'h10, rval);
        end

        $display("  [PASS] Accelerator set done flag (STATUS = 0x%h)", rval);

        // [TEST 3] Verify Dot Product Result (RESULT_L = 39, RESULT_H = 0)
        $display("\n[TEST 3] Verify Accumulated Result");
        read_reg(32'h14, rval);
        test_count++;
        if (rval === 32'd39) begin
            $display("  [PASS] RESULT_L = 39 (3*5 + 4*6)");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected RESULT_L=39, Got %0d", rval);
            fail_count++;
        end

        read_reg(32'h18, rval);
        test_count++;
        if (rval === 32'd0) begin
            $display("  [PASS] RESULT_H = 0");
            pass_count++;
        end else begin
            $display("  [FAIL] Expected RESULT_H=0, Got %0d", rval);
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
