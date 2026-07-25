// ============================================================================
// System Top-Level SoC Module
// ============================================================================
// Description:
//   Top-level SoC integrating RV32I CPU core, Instruction Memory, Data Memory,
//   and Memory-Mapped MAC AI Accelerator with address decoding and bus arbitration.
// ============================================================================

`timescale 1ns / 1ps

module system_top #(
    parameter IMEM_DEPTH = 1024,
    parameter DMEM_DEPTH = 1024,
    parameter INIT_FILE  = ""
)(
    input  logic clk,    // System clock
    input  logic rst_n   // Active-low reset
);

    // ========================================================================
    // Interconnect Wires
    // ========================================================================

    // CPU <-> Instruction Memory
    logic [31:0] cpu_instr_addr;
    logic [31:0] cpu_instruction;

    // CPU <-> System Memory Bus
    logic [31:0] cpu_data_addr;
    logic [31:0] cpu_data_write_data;
    logic [31:0] cpu_data_read_data;
    logic        cpu_data_mem_write;
    logic        cpu_data_mem_read;
    logic [1:0]  cpu_data_mem_size;

    // Memory Decoder & Mux Selects
    logic is_acc_access;
    assign is_acc_access = (cpu_data_addr >= 32'h10000000);

    // CPU <-> MAC Accelerator Bus
    logic        acc_bus_write;
    logic        acc_bus_read;
    logic [31:0] acc_bus_rdata;

    assign acc_bus_write = cpu_data_mem_write & is_acc_access;
    assign acc_bus_read  = cpu_data_mem_read  & is_acc_access;

    // MAC Accelerator <-> Data Memory Read Interface
    logic        acc_mem_read_req;
    logic [31:0] acc_mem_read_addr;
    logic [31:0] acc_mem_read_data;

    // Data Memory Bus Arbitration
    logic [31:0] dmem_addr;
    logic [31:0] dmem_write_data;
    logic [31:0] dmem_read_data;
    logic        dmem_mem_write;
    logic        dmem_mem_read;
    logic [1:0]  dmem_mem_size;

    // Muxing Data Memory interface (Accelerator fetch has priority when active)
    always @(*) begin
        if (acc_mem_read_req) begin
            dmem_addr       = acc_mem_read_addr;
            dmem_write_data = 32'h00000000;
            dmem_mem_write  = 1'b0;
            dmem_mem_read   = 1'b1;
            dmem_mem_size   = 2'b10; // Word read
        end else begin
            dmem_addr       = cpu_data_addr;
            dmem_write_data = cpu_data_write_data;
            dmem_mem_write  = cpu_data_mem_write & (~is_acc_access);
            dmem_mem_read   = cpu_data_mem_read  & (~is_acc_access);
            dmem_mem_size   = cpu_data_mem_size;
        end
    end

    // Route Read Data to CPU (Data Memory vs Accelerator Registers)
    assign cpu_data_read_data = is_acc_access ? acc_bus_rdata : dmem_read_data;
    assign acc_mem_read_data  = dmem_read_data;

    // ========================================================================
    // Module Instantiations
    // ========================================================================

    // 1. RISC-V CPU Core
    riscv_core cpu_inst (
        .clk             (clk),
        .rst_n           (rst_n),
        .instr_addr      (cpu_instr_addr),
        .instruction     (cpu_instruction),
        .data_addr       (cpu_data_addr),
        .data_write_data (cpu_data_write_data),
        .data_read_data  (cpu_data_read_data),
        .data_mem_write  (cpu_data_mem_write),
        .data_mem_read   (cpu_data_mem_read),
        .data_mem_size   (cpu_data_mem_size)
    );

    // 2. Instruction Memory
    instruction_memory #(
        .DEPTH     (IMEM_DEPTH),
        .INIT_FILE (INIT_FILE)
    ) imem_inst (
        .addr        (cpu_instr_addr),
        .instruction (cpu_instruction)
    );

    // 3. Data Memory
    data_memory #(
        .DEPTH (DMEM_DEPTH)
    ) dmem_inst (
        .clk        (clk),
        .rst_n      (rst_n),
        .addr       (dmem_addr),
        .write_data (dmem_write_data),
        .mem_write  (dmem_mem_write),
        .mem_read   (dmem_mem_read),
        .mem_size   (dmem_mem_size),
        .read_data  (dmem_read_data)
    );

    // 4. Memory-Mapped MAC Accelerator
    mac_accelerator acc_inst (
        .clk           (clk),
        .rst_n         (rst_n),
        .bus_addr      (cpu_data_addr),
        .bus_wdata     (cpu_data_write_data),
        .bus_rdata     (acc_bus_rdata),
        .bus_write     (acc_bus_write),
        .bus_read      (acc_bus_read),
        .mem_read_req  (acc_mem_read_req),
        .mem_read_addr (acc_mem_read_addr),
        .mem_read_data (acc_mem_read_data)
    );

endmodule
