// ============================================================================
// MAC Accelerator Control FSM Module
// ============================================================================
// Description:
//   State machine controlling vector dot product computation.
//   Sequences through IDLE -> LOAD_A -> LOAD_B -> COMPUTE -> DONE.
// ============================================================================

`timescale 1ns / 1ps

module mac_fsm (
    input  logic        clk,            // System clock
    input  logic        rst_n,          // Active-low reset
    input  logic        start,          // Start command
    input  logic [31:0] base_addr_a,    // Base address for vector A
    input  logic [31:0] base_addr_b,    // Base address for vector B
    input  logic [31:0] count,          // Number of elements in dot product
    
    // Status Flags
    output logic        busy,           // 1 during computation
    output logic        done,           // 1 when computation finished
    
    // Memory Interface
    output logic        mem_read,       // Read enable to Memory Bus
    output logic [31:0] mem_addr,       // Read address to Memory Bus
    input  logic [31:0] mem_rdata,      // Read data from Memory Bus
    
    // MAC Unit Control
    output logic signed [31:0] op_a,    // Current operand A
    output logic signed [31:0] op_b,    // Current operand B
    output logic        accumulate_en,  // MAC accumulate enable
    output logic        clr_acc         // MAC accumulator clear
);

    // State Encoding
    typedef enum logic [2:0] {
        IDLE    = 3'b000,
        LOAD_A  = 3'b001,
        LOAD_B  = 3'b010,
        COMPUTE = 3'b011,
        DONE    = 3'b100
    } state_t;

    state_t current_state, next_state;

    logic [31:0] elem_idx;
    logic signed [31:0] reg_op_a;
    logic signed [31:0] reg_op_b;

    // FSM State Register
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_state <= IDLE;
            elem_idx      <= 32'd0;
            reg_op_a      <= 32'sd0;
            reg_op_b      <= 32'sd0;
        end else begin
            current_state <= next_state;

            if ((current_state == IDLE || current_state == DONE) && start) begin
                elem_idx <= 32'd0;
            end else if (current_state == LOAD_A) begin
                reg_op_a <= $signed(mem_rdata);
            end else if (current_state == LOAD_B) begin
                reg_op_b <= $signed(mem_rdata);
            end else if (current_state == COMPUTE) begin
                elem_idx <= elem_idx + 32'd1;
            end
        end
    end

    // FSM Next State & Output Logic
    always @(*) begin
        // Default outputs
        next_state    = current_state;
        busy          = 1'b1;
        done          = 1'b0;
        mem_read      = 1'b0;
        mem_addr      = 32'h00000000;
        accumulate_en = 1'b0;
        clr_acc       = 1'b0;
        op_a          = reg_op_a;
        op_b          = reg_op_b;

        case (current_state)
            IDLE: begin
                busy = 1'b0;
                if (start) begin
                    clr_acc = 1'b1;
                    if (count == 32'd0)
                        next_state = DONE;
                    else
                        next_state = LOAD_A;
                end
            end

            LOAD_A: begin
                mem_read   = 1'b1;
                mem_addr   = base_addr_a + (elem_idx << 2);
                next_state = LOAD_B;
            end

            LOAD_B: begin
                mem_read   = 1'b1;
                mem_addr   = base_addr_b + (elem_idx << 2);
                next_state = COMPUTE;
            end

            COMPUTE: begin
                accumulate_en = 1'b1;
                if (elem_idx + 32'd1 >= count)
                    next_state = DONE;
                else
                    next_state = LOAD_A;
            end

            DONE: begin
                busy = 1'b0;
                done = 1'b1;
                if (start) begin
                    clr_acc = 1'b1;
                    if (count == 32'd0)
                        next_state = DONE;
                    else
                        next_state = LOAD_A;
                end else begin
                    next_state = DONE;
                end
            end

            default: next_state = IDLE;
        endcase
    end

endmodule
