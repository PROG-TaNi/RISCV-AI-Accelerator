// ============================================================================
// Memory-Mapped MAC AI Accelerator Top Module
// ============================================================================
// Description:
//   Memory-mapped hardware MAC accelerator for vector dot product calculation.
//   Base Address: 0x10000000
//
// Register Map:
//   Offset 0x00: COMMAND   (W  - Write 0x01 to start)
//   Offset 0x04: ADDR_A    (RW - Base address of vector A)
//   Offset 0x08: ADDR_B    (RW - Base address of vector B)
//   Offset 0x0C: COUNT     (RW - Element count)
//   Offset 0x10: STATUS    (R  - [0]:busy, [1]:done)
//   Offset 0x14: RESULT_L  (R  - Lower 32 bits of accumulated result)
//   Offset 0x18: RESULT_H  (R  - Upper 32 bits of accumulated result)
// ============================================================================

`timescale 1ns / 1ps

module mac_accelerator (
    input  logic        clk,            // System clock
    input  logic        rst_n,          // Active-low reset
    
    // CPU Bus Interface (Memory-Mapped Registers)
    input  logic [31:0] bus_addr,       // Byte address from CPU
    input  logic [31:0] bus_wdata,      // Write data from CPU
    output logic [31:0] bus_rdata,      // Read data to CPU
    input  logic        bus_write,      // Bus write enable
    input  logic        bus_read,       // Bus read enable
    
    // Memory Bus Master Interface (For fetching vector operands from Data Memory)
    output logic        mem_read_req,   // Read request to Data Memory
    output logic [31:0] mem_read_addr,  // Address to Data Memory
    input  logic [31:0] mem_read_data   // Read data from Data Memory
);

    // ========================================================================
    // Internal Registers
    // ========================================================================
    logic [31:0] reg_addr_a;
    logic [31:0] reg_addr_b;
    logic [31:0] reg_count;
    logic        start_pulse;

    // FSM & MAC Unit Signals
    logic        fsm_busy;
    logic        fsm_done;
    logic signed [31:0] mac_op_a;
    logic signed [31:0] mac_op_b;
    logic        mac_accumulate_en;
    logic        mac_clr_acc;
    logic signed [63:0] mac_result;

    // Address Offset (relative to 0x10000000)
    logic [4:0] reg_offset;
    assign reg_offset = bus_addr[4:0];

    // ========================================================================
    // CPU Bus Write Logic
    // ========================================================================
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            reg_addr_a  <= 32'h00000000;
            reg_addr_b  <= 32'h00000000;
            reg_count   <= 32'h00000000;
            start_pulse <= 1'b0;
        end else begin
            start_pulse <= 1'b0; // Default self-clearing pulse
            if (bus_write) begin
                case (reg_offset)
                    5'h00: begin // COMMAND
                        if (bus_wdata[0] == 1'b1) begin
                            start_pulse <= 1'b1;
                        end
                    end
                    5'h04: reg_addr_a <= bus_wdata; // ADDR_A
                    5'h08: reg_addr_b <= bus_wdata; // ADDR_B
                    5'h0C: reg_count  <= bus_wdata; // COUNT
                    default: ;
                endcase
            end
        end
    end

    // ========================================================================
    // CPU Bus Read Logic
    // ========================================================================
    always @(*) begin
        if (bus_read) begin
            case (reg_offset)
                5'h04: bus_rdata = reg_addr_a;
                5'h08: bus_rdata = reg_addr_b;
                5'h0C: bus_rdata = reg_count;
                5'h10: bus_rdata = {30'b0, fsm_done, fsm_busy}; // STATUS: [1]=done, [0]=busy
                5'h14: bus_rdata = mac_result[31:0];            // RESULT_L
                5'h18: bus_rdata = mac_result[63:32];           // RESULT_H
                default: bus_rdata = 32'h00000000;
            endcase
        end else begin
            bus_rdata = 32'h00000000;
        end
    end

    // ========================================================================
    // Instantiations: MAC FSM & MAC Unit
    // ========================================================================

    mac_fsm fsm_inst (
        .clk           (clk),
        .rst_n         (rst_n),
        .start         (start_pulse),
        .base_addr_a   (reg_addr_a),
        .base_addr_b   (reg_addr_b),
        .count         (reg_count),
        .busy          (fsm_busy),
        .done          (fsm_done),
        .mem_read      (mem_read_req),
        .mem_addr      (mem_read_addr),
        .mem_rdata     (mem_read_data),
        .op_a          (mac_op_a),
        .op_b          (mac_op_b),
        .accumulate_en (mac_accumulate_en),
        .clr_acc       (mac_clr_acc)
    );

    mac_unit mac_inst (
        .clk           (clk),
        .rst_n         (rst_n),
        .operand_a     (mac_op_a),
        .operand_b     (mac_op_b),
        .accumulate_en (mac_accumulate_en),
        .clr_acc       (mac_clr_acc),
        .result        (mac_result)
    );

endmodule
