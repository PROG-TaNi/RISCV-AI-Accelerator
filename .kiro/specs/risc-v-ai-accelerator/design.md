# Design Document: RISC-V Single Cycle Processor with Memory-Mapped AI Accelerator

## Overview

This document specifies the technical design for a complete RISC-V RV32I single-cycle processor integrated with a memory-mapped MAC (Multiply-Accumulate) accelerator. The system enables efficient dot product computation through hardware acceleration while maintaining architectural simplicity suitable for educational purposes and technical interviews.

### System Summary

The processor implements the RV32I base integer instruction set, executing one instruction per clock cycle through a classical five-stage datapath (fetch, decode, execute, memory, writeback) collapsed into combinational logic with a single register update. The MAC accelerator operates as a memory-mapped peripheral at base address 0x10000000, controlled by an FSM that manages operand loading, computation, and result reporting.

### Key Design Decisions

1. **Single-Cycle Architecture**: All instruction execution completes in one clock cycle, simplifying timing analysis at the cost of maximum clock frequency
2. **Memory-Mapped Accelerator**: Standard load/store instructions configure and control the accelerator, avoiding custom instruction extensions
3. **Separate Instruction/Data Memories**: Harvard architecture enables simultaneous instruction fetch and data access
4. **64-bit Accumulator**: Prevents overflow during dot product computation of 32-bit operands
5. **CPU-Priority Arbitration**: CPU memory requests take precedence when accelerator attempts concurrent access

### Technology Stack

- **HDL**: SystemVerilog (IEEE 1800-2017)
- **Simulators**: Icarus Verilog 12.0+ or Verilator 5.0+
- **Waveform Viewer**: GTKWave
- **Assembler**: Custom Python-based RISC-V assembler
- **Build System**: GNU Make

## Architecture

### System Block Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                        RISC-V CPU Core                          │
│  ┌──────┐    ┌──────────────┐    ┌─────────┐    ┌──────────┐  │
│  │  PC  │───>│ Instruction  │───>│ Decode/ │───>│ Register │  │
│  │      │    │    Memory    │    │ Control │    │   File   │  │
│  └──┬───┘    └──────────────┘    └─────────┘    └────┬─────┘  │
│     │                                                     │        │
│     │           ┌─────────┐         ┌────────┐          │        │
│     │           │ Branch  │         │  ALU   │<─────────┤        │
│     │           │  Unit   │         │        │          │        │
│     │           └────┬────┘         └───┬────┘          │        │
│     │                │                  │                │        │
│     └────────────────┴──────────────────┴────────────────┘        │
│                      │                  │                          │
└──────────────────────┼──────────────────┼──────────────────────────┘
                       │                  │
                       v                  v
              ┌────────────────────────────────────┐
              │      Memory Address Decoder        │
              └────────┬────────────────────┬──────┘
                       │                    │
        ┌──────────────┴──────┐   ┌────────┴──────────────────────┐
        │    Data Memory      │   │  MAC Accelerator (0x10000000) │
        │    (0x00000000 -    │   │  ┌──────────────────────┐     │
        │     0x0FFFFFFF)     │   │  │  Control Registers   │     │
        │                     │   │  │  - Command (0x00)    │     │
        │  ┌─────────────┐   │   │  │  - Addr_A  (0x04)    │     │
        │  │ 4KB Storage │   │<──┼──│  - Addr_B  (0x08)    │     │
        │  │ Word-aligned│   │   │  │  - Count   (0x0C)    │     │
        │  └─────────────┘   │   │  │  - Status  (0x10)    │     │
        └─────────────────────┘   │  │  - Result_L(0x14)    │     │
                                  │  │  - Result_H(0x18)    │     │
                                  │  └──────────┬───────────┘     │
                                  │             │                  │
                                  │  ┌──────────┴───────────┐     │
                                  │  │  Control FSM         │     │
                                  │  │  IDLE→LOAD→COMPUTE   │     │
                                  │  │       →DONE→IDLE     │     │
                                  │  └──────────┬───────────┘     │
                                  │             │                  │
                                  │  ┌──────────┴───────────┐     │
                                  │  │   MAC Unit           │     │
                                  │  │   Result = Σ(A[i]*B[i])│   │
                                  │  │   64-bit accumulator │     │
                                  │  └──────────────────────┘     │
                                  └────────────────────────────────┘
```

### Memory Map

| Address Range | Component | Description |
|--------------|-----------|-------------|
| 0x00000000 - 0x00000FFF | Instruction Memory | 4KB read-only instruction storage |
| 0x00000000 - 0x0FFFFFFF | Data Memory | 4KB read-write data storage |
| 0x10000000 - 0x1000001F | MAC Accelerator | Memory-mapped control registers |

### Accelerator Register Map

| Offset | Register | Access | Width | Description |
|--------|----------|--------|-------|-------------|
| 0x00 | COMMAND | W | 32-bit | Write 0x01 to start computation |
| 0x04 | ADDR_A | R/W | 32-bit | Base address of operand A array |
| 0x08 | ADDR_B | R/W | 32-bit | Base address of operand B array |
| 0x0C | COUNT | R/W | 32-bit | Number of elements in dot product |
| 0x10 | STATUS | R | 32-bit | [0]=busy, [1]=done, [31:2]=reserved |
| 0x14 | RESULT_L | R | 32-bit | Lower 32 bits of 64-bit result |
| 0x18 | RESULT_H | R | 32-bit | Upper 32 bits of 64-bit result |

## Components and Interfaces

### 1. Program Counter (pc.sv)

**Purpose**: Tracks the address of the currently executing instruction and calculates next instruction address.

**Module Interface**:
```systemverilog
module pc (
    input  logic        clk,           // System clock
    input  logic        rst_n,         // Active-low reset
    input  logic        branch_taken,  // Branch condition met
    input  logic [31:0] branch_target, // Target address for branches/jumps
    output logic [31:0] pc_out         // Current program counter value
);
```

**Behavior**:
- On reset: `pc_out <= 32'h00000000`
- On branch_taken: `pc_out <= branch_target`
- Normal operation: `pc_out <= pc_out + 4`
- Guarantee: `pc_out[1:0]` always equals `2'b00` (word-aligned)

**State Storage**: 32-bit register holding current PC value

### 2. Instruction Memory (instruction_memory.sv)

**Purpose**: Stores RISC-V machine code and provides instruction fetch capability.

**Module Interface**:
```systemverilog
module instruction_memory #(
    parameter DEPTH = 1024  // Number of 32-bit instruction words
)(
    input  logic [31:0] addr,        // Byte address (word-aligned)
    output logic [31:0] instruction  // Fetched instruction
);
```

**Behavior**:
- Combinational read: `instruction = mem[addr[11:2]]` (byte address → word index)
- Initialization: Load from `program.hex` using `$readmemh` at simulation start
- Invalid addresses: Return `32'h00000013` (NOP = ADDI x0, x0, 0)

**Storage**: Array `logic [31:0] mem [0:DEPTH-1]`

**Timing**: Zero-cycle read (combinational)

### 3. Data Memory (data_memory.sv)

**Purpose**: Provides read-write storage for program data and stack.

**Module Interface**:
```systemverilog
module data_memory #(
    parameter DEPTH = 1024  // Number of 32-bit words
)(
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] addr,      // Byte address
    input  logic [31:0] write_data,
    input  logic        mem_write, // Write enable
    input  logic        mem_read,  // Read enable
    input  logic [1:0]  mem_size,  // 00=byte, 01=half, 10=word
    output logic [31:0] read_data
);
```

**Behavior**:
- **Write**: On `posedge clk` when `mem_write=1`, store data at word index `addr[11:2]`
- **Read**: Combinational output based on `mem_size`
  - Byte (00): Sign-extend `mem[addr[11:2]][7:0]`
  - Halfword (01): Sign-extend `mem[addr[11:2]][15:0]`
  - Word (10): Return full `mem[addr[11:2]][31:0]`
- **Reset**: Memory contents persist through reset (no clear)

**Storage**: Array `logic [31:0] mem [0:DEPTH-1]`

### 4. Register File (register_file.sv)

**Purpose**: Implements 32 RISC-V general-purpose registers with dual read ports and single write port.

**Module Interface**:
```systemverilog
module register_file (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [4:0]  rs1_addr,    // Read port 1 address
    input  logic [4:0]  rs2_addr,    // Read port 2 address
    input  logic [4:0]  rd_addr,     // Write destination address
    input  logic [31:0] rd_data,     // Write data
    input  logic        reg_write,   // Write enable
    output logic [31:0] rs1_data,    // Read port 1 data
    output logic [31:0] rs2_data     // Read port 2 data
);
```

**Behavior**:
- **Read**: Combinational reads
  ```systemverilog
  rs1_data = (rs1_addr == 5'b0) ? 32'h0 : registers[rs1_addr];
  rs2_data = (rs2_addr == 5'b0) ? 32'h0 : registers[rs2_addr];
  ```
- **Write**: On `posedge clk` when `reg_write=1` and `rd_addr != 5'b0`
  ```systemverilog
  if (reg_write && rd_addr != 5'b0)
      registers[rd_addr] <= rd_data;
  ```
- **x0 Hardwiring**: Always returns 0, writes to x0 are discarded

**Storage**: Array `logic [31:0] registers [1:31]` (x0 not stored)

### 5. Arithmetic Logic Unit (alu.sv)

**Purpose**: Performs arithmetic, logical, and comparison operations.

**Module Interface**:
```systemverilog
module alu (
    input  logic [31:0] operand_a,
    input  logic [31:0] operand_b,
    input  logic [3:0]  alu_op,     // Operation selector
    output logic [31:0] result,
    output logic        zero        // Result == 0 flag
);
```

**ALU Operations**:
| alu_op | Mnemonic | Operation | Description |
|--------|----------|-----------|-------------|
| 4'b0000 | ADD | result = A + B | Addition |
| 4'b0001 | SUB | result = A - B | Subtraction |
| 4'b0010 | AND | result = A & B | Bitwise AND |
| 4'b0011 | OR | result = A \| B | Bitwise OR |
| 4'b0100 | XOR | result = A ^ B | Bitwise XOR |
| 4'b0101 | SLL | result = A << B[4:0] | Shift left logical |
| 4'b0110 | SRL | result = A >> B[4:0] | Shift right logical |
| 4'b0111 | SRA | result = A >>> B[4:0] | Shift right arithmetic |
| 4'b1000 | SLT | result = ($signed(A) < $signed(B)) ? 1 : 0 | Set if less than (signed) |
| 4'b1001 | SLTU | result = (A < B) ? 1 : 0 | Set if less than (unsigned) |

**Behavior**: Fully combinational, output updates immediately when inputs change.

**Zero Flag**: `zero = (result == 32'h0)`

### 6. Immediate Generator (immediate_gen.sv)

**Purpose**: Extracts and sign-extends immediate values from instruction encodings.

**Module Interface**:
```systemverilog
module immediate_gen (
    input  logic [31:0] instruction,
    input  logic [2:0]  imm_type,   // Encoding type selector
    output logic [31:0] immediate
);
```

**Immediate Types**:
| imm_type | Type | Format | Extraction |
|----------|------|--------|------------|
| 3'b000 | I-type | inst[31:20] | `{{20{inst[31]}}, inst[31:20]}` |
| 3'b001 | S-type | inst[31:25,11:7] | `{{20{inst[31]}}, inst[31:25], inst[11:7]}` |
| 3'b010 | B-type | inst[31,7,30:25,11:8] | `{{19{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8], 1'b0}` |
| 3'b011 | U-type | inst[31:12] | `{inst[31:12], 12'b0}` |
| 3'b100 | J-type | inst[31,19:12,20,30:21] | `{{11{inst[31]}}, inst[31], inst[19:12], inst[20], inst[30:21], 1'b0}` |

**Behavior**: Fully combinational.

### 7. Control Unit (control_unit.sv)

**Purpose**: Decodes instruction opcode and generates control signals for datapath.

**Module Interface**:
```systemverilog
module control_unit (
    input  logic [6:0] opcode,      // inst[6:0]
    input  logic [2:0] funct3,      // inst[14:12]
    input  logic [6:0] funct7,      // inst[31:25]
    output logic       reg_write,   // Enable register file write
    output logic       mem_write,   // Enable data memory write
    output logic       mem_read,    // Enable data memory read
    output logic       mem_to_reg,  // Select memory data for register write
    output logic       alu_src,     // Select immediate (1) or rs2 (0) for ALU
    output logic       branch,      // Instruction is a branch
    output logic       jump,        // Instruction is a jump
    output logic [3:0] alu_op,      // ALU operation code
    output logic [2:0] imm_type     // Immediate format type
);
```

**Opcode Decoding Table**:
| Opcode | Type | Instructions | Control Signals |
|--------|------|--------------|-----------------|
| 7'b0110011 | R-type | ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU | reg_write=1, alu_src=0 |
| 7'b0010011 | I-type | ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI | reg_write=1, alu_src=1, imm_type=I |
| 7'b0000011 | I-type | LW, LH, LB | reg_write=1, mem_read=1, mem_to_reg=1, alu_src=1, imm_type=I |
| 7'b0100011 | S-type | SW, SH, SB | mem_write=1, alu_src=1, imm_type=S |
| 7'b1100011 | B-type | BEQ, BNE, BLT, BGE, BLTU, BGEU | branch=1, alu_src=0, imm_type=B |
| 7'b1101111 | J-type | JAL | reg_write=1, jump=1, imm_type=J |
| 7'b1100111 | I-type | JALR | reg_write=1, jump=1, alu_src=1, imm_type=I |
| 7'b0110111 | U-type | LUI | reg_write=1, imm_type=U |
| 7'b0010111 | U-type | AUIPC | reg_write=1, imm_type=U |

**Behavior**: Fully combinational decode logic.

### 8. Branch Unit (branch_unit.sv)

**Purpose**: Evaluates branch conditions and determines if branch should be taken.

**Module Interface**:
```systemverilog
module branch_unit (
    input  logic [31:0] rs1_data,
    input  logic [31:0] rs2_data,
    input  logic [2:0]  funct3,      // Branch type from instruction
    input  logic        branch,      // Branch instruction flag from control
    output logic        branch_taken
);
```

**Branch Condition Table**:
| funct3 | Mnemonic | Condition | Expression |
|--------|----------|-----------|------------|
| 3'b000 | BEQ | Equal | `branch_taken = branch && (rs1_data == rs2_data)` |
| 3'b001 | BNE | Not equal | `branch_taken = branch && (rs1_data != rs2_data)` |
| 3'b100 | BLT | Less than (signed) | `branch_taken = branch && ($signed(rs1_data) < $signed(rs2_data))` |
| 3'b101 | BGE | Greater or equal (signed) | `branch_taken = branch && ($signed(rs1_data) >= $signed(rs2_data))` |
| 3'b110 | BLTU | Less than (unsigned) | `branch_taken = branch && (rs1_data < rs2_data)` |
| 3'b111 | BGEU | Greater or equal (unsigned) | `branch_taken = branch && (rs1_data >= rs2_data)` |

**Behavior**: Fully combinational evaluation.

### 9. RISC-V Core (riscv_core.sv)

**Purpose**: Top-level integration of all CPU components into single-cycle processor.

**Module Interface**:
```systemverilog
module riscv_core (
    input  logic        clk,
    input  logic        rst_n,
    // Data memory interface
    output logic [31:0] data_addr,
    output logic [31:0] data_write,
    output logic        data_mem_write,
    output logic        data_mem_read,
    output logic [1:0]  data_mem_size,
    input  logic [31:0] data_read,
    // Instruction memory interface
    output logic [31:0] instr_addr,
    input  logic [31:0] instruction
);
```

**Internal Datapath**:
```
PC → Instruction Memory → Decoder → Control Unit
                             ↓
                        Register File → ALU → Data Memory
                             ↓           ↓
                        Immediate Gen    Branch Unit
```

**Execution Sequence** (all in one cycle):
1. **Fetch**: PC drives instruction memory address, instruction returned combinationally
2. **Decode**: Control unit decodes opcode/funct fields, immediate generator extracts constants
3. **Execute**: Register file reads operands, ALU computes result, branch unit evaluates conditions
4. **Memory**: Data memory accessed if load/store instruction
5. **Writeback**: Register file writes result on clock edge, PC updates to next instruction

**Critical Paths**:
- Longest: PC → Instr Mem → Decode → Reg File → ALU → Data Mem → Reg File
- Sets maximum clock frequency

### 10. MAC Unit (mac_unit.sv)

**Purpose**: Performs multiply-accumulate operation for dot product computation.

**Module Interface**:
```systemverilog
module mac_unit (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] operand_a,
    input  logic [31:0] operand_b,
    input  logic        accumulate_enable,  // 1=accumulate, 0=replace
    input  logic        mac_enable,         // Perform MAC operation
    output logic [63:0] result              // 64-bit accumulated result
);
```

**Behavior**:
```systemverilog
logic signed [63:0] product;
assign product = $signed(operand_a) * $signed(operand_b);

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        result <= 64'h0;
    else if (mac_enable) begin
        if (accumulate_enable)
            result <= result + product;
        else
            result <= product;
    end
end
```

**Timing**: Operation completes in one clock cycle, result available next cycle.

### 11. Accelerator Control FSM (mac_fsm.sv)

**Purpose**: State machine controlling accelerator operation sequence.

**Module Interface**:
```systemverilog
module mac_fsm (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        start,          // Start command from CPU
    input  logic [31:0] element_count,  // Number of vector elements
    output logic        busy,           // Operation in progress
    output logic        done,           // Operation complete
    output logic        mem_read_req,   // Request data memory read
    output logic        mac_enable,     // Enable MAC unit
    output logic        accumulate_en,  // MAC accumulate mode
    output logic [31:0] read_addr_a,    // Current address for operand A
    output logic [31:0] read_addr_b,    // Current address for operand B
    input  logic [31:0] base_addr_a,    // Base address of array A
    input  logic [31:0] base_addr_b     // Base address of array B
);
```

**State Diagram**:
```
                   ┌─────────┐
                   │  IDLE   │ (busy=0, done=0)
                   └────┬────┘
                        │ start=1
                        v
                   ┌─────────┐
              ┌───>│  LOAD   │ (busy=1, mem_read_req=1)
              │    └────┬────┘
              │         │ loaded_count == element_count
              │         v
              │    ┌─────────┐
              │    │ COMPUTE │ (busy=1, mac_enable=1)
              │    └────┬────┘
              │         │ compute_count == element_count
              │         v
              │    ┌─────────┐
              │    │  DONE   │ (busy=0, done=1)
              │    └────┬────┘
              │         │ result_read
              │         v
              └─────────┘
```

**State Transition Table**:
| Current State | Condition | Next State | Actions |
|---------------|-----------|------------|---------|
| IDLE | start=0 | IDLE | busy=0, done=0 |
| IDLE | start=1 && count>0 | LOAD | busy=1, load_index=0 |
| IDLE | start=1 && count=0 | DONE | busy=0, done=1 |
| LOAD | load_index < count | LOAD | mem_read_req=1, load_index++ |
| LOAD | load_index == count | COMPUTE | compute_index=0 |
| COMPUTE | compute_index < count | COMPUTE | mac_enable=1, accumulate_en=(index>0) |
| COMPUTE | compute_index == count | DONE | busy=0, done=1 |
| DONE | result_read=1 | IDLE | busy=0, done=0 |

**Internal Counters**:
- `load_index`: Tracks number of operand pairs loaded (0 to element_count-1)
- `compute_index`: Tracks number of MAC operations performed (0 to element_count-1)

### 12. Memory-Mapped Accelerator Interface (mac_accelerator.sv)

**Purpose**: Integrates MAC unit and FSM with memory-mapped register interface.

**Module Interface**:
```systemverilog
module mac_accelerator (
    input  logic        clk,
    input  logic        rst_n,
    // CPU memory-mapped interface
    input  logic [31:0] cpu_addr,
    input  logic [31:0] cpu_write_data,
    input  logic        cpu_write_enable,
    input  logic        cpu_read_enable,
    output logic [31:0] cpu_read_data,
    output logic        reg_access,      // Address decodes to accelerator
    // Data memory interface for operand fetch
    output logic [31:0] mem_addr,
    output logic        mem_read_req,
    input  logic [31:0] mem_read_data
);
```

**Register Decode Logic**:
```systemverilog
wire reg_select = (cpu_addr[31:5] == 27'h0800000);  // 0x10000000 - 0x1000001F
wire [4:0] reg_offset = cpu_addr[4:0];
assign reg_access = reg_select;
```

**Register Implementations**:

- **COMMAND (0x00)**: Write-only, triggers `start` signal when value=0x01
- **ADDR_A (0x04)**: R/W register storing base address for operand A array
- **ADDR_B (0x08)**: R/W register storing base address for operand B array
- **COUNT (0x0C)**: R/W register storing element count
- **STATUS (0x10)**: Read-only, `{30'b0, done, busy}`
- **RESULT_L (0x14)**: Read-only, `result[31:0]`
- **RESULT_H (0x18)**: Read-only, `result[63:32]`

**Read Logic**:
```systemverilog
always_comb begin
    case (reg_offset)
        5'h04: cpu_read_data = addr_a_reg;
        5'h08: cpu_read_data = addr_b_reg;
        5'h0C: cpu_read_data = count_reg;
        5'h10: cpu_read_data = {30'b0, done, busy};
        5'h14: cpu_read_data = mac_result[31:0];
        5'h18: cpu_read_data = mac_result[63:32];
        default: cpu_read_data = 32'h0;
    endcase
end
```

### 13. System Interconnect (system_top.sv)

**Purpose**: Top-level integration connecting CPU, memories, and accelerator.

**Module Interface**:
```systemverilog
module system_top (
    input  logic clk,
    input  logic rst_n
);
```

**Address Decoding**:
```systemverilog
wire cpu_to_data_mem = (cpu_data_addr < 32'h10000000);
wire cpu_to_accelerator = (cpu_data_addr >= 32'h10000000) && 
                           (cpu_data_addr < 32'h10000020);
```

**Memory Arbitration** (CPU priority):
```systemverilog
assign data_mem_addr = accelerator_mem_req ? accelerator_mem_addr : cpu_data_addr;
assign data_mem_read = accelerator_mem_req ? 1'b1 : cpu_data_mem_read;
assign data_mem_write = accelerator_mem_req ? 1'b0 : cpu_data_mem_write;
```

**Read Data Multiplexing**:
```systemverilog
assign cpu_data_read = cpu_to_accelerator ? accelerator_read_data : data_mem_read_data;
```

## Data Models

### Instruction Encoding

All instructions are 32 bits wide, following RISC-V RV32I encoding:

**R-Type** (Register-Register operations):
```
31      25 24  20 19  15 14  12 11   7 6      0
┌─────────┬──────┬──────┬──────┬──────┬────────┐
│ funct7  │  rs2 │  rs1 │funct3│  rd  │ opcode │
└─────────┴──────┴──────┴──────┴──────┴────────┘
```

**I-Type** (Immediate operations):
```
31            20 19  15 14  12 11   7 6      0
┌───────────────┬──────┬──────┬──────┬────────┐
│   imm[11:0]   │  rs1 │funct3│  rd  │ opcode │
└───────────────┴──────┴──────┴──────┴────────┘
```

**S-Type** (Store operations):
```
31      25 24  20 19  15 14  12 11   7 6      0
┌─────────┬──────┬──────┬──────┬──────┬────────┐
│imm[11:5]│  rs2 │  rs1 │funct3│imm[4:0]│opcode│
└─────────┴──────┴──────┴──────┴──────┴────────┘
```

**B-Type** (Branch operations):
```
31   30    25 24  20 19  15 14  12 11  8 7    6      0
┌──┬────────┬──────┬──────┬──────┬──────┬──┬────────┐
│imm│imm[10:5]│ rs2 │  rs1 │funct3│imm[4:1]│imm│opcode│
│[12]│        │      │      │      │        │[11]│    │
└──┴────────┴──────┴──────┴──────┴──────┴──┴────────┘
```

**U-Type** (Upper immediate operations):
```
31                    12 11   7 6      0
┌─────────────────────────┬──────┬────────┐
│      imm[31:12]         │  rd  │ opcode │
└─────────────────────────┴──────┴────────┘
```

**J-Type** (Jump operations):
```
31   30       21 20  19    12 11   7 6      0
┌──┬───────────┬──┬─────────┬──────┬────────┐
│imm│ imm[10:1] │imm│imm[19:12]│ rd │ opcode │
│[20]│           │[11]│         │    │        │
└──┴───────────┴──┴─────────┴──────┴────────┘
```

### Memory Layout

**Data Memory** (0x00000000 - 0x0FFFFFFF):
```
0x00000000  ┌──────────────────┐
            │  Program Data    │
            │  (variables,     │
            │   arrays, etc)   │
0x00000FFC  └──────────────────┘
```

**Accelerator Registers** (0x10000000 - 0x1000001F):
```
0x10000000  ┌──────────────────┐  COMMAND (W)
0x10000004  ├──────────────────┤  ADDR_A (R/W)
0x10000008  ├──────────────────┤  ADDR_B (R/W)
0x1000000C  ├──────────────────┤  COUNT (R/W)
0x10000010  ├──────────────────┤  STATUS (R)
0x10000014  ├──────────────────┤  RESULT_L (R)
0x10000018  ├──────────────────┤  RESULT_H (R)
0x1000001C  └──────────────────┘  (reserved)
```

### Transaction Formats

**CPU-Accelerator Interaction Sequence**:
```
1. CPU: SW addr_a, ADDR_A(x0)       // Write base address of array A
2. CPU: SW addr_b, ADDR_B(x0)       // Write base address of array B
3. CPU: SW count, COUNT(x0)         // Write element count
4. CPU: LI t0, 0x01
   CPU: SW t0, COMMAND(x0)          // Start computation
5. CPU: LW t1, STATUS(x0)           // Poll status
   CPU: ANDI t2, t1, 0x01           // Check busy bit
   CPU: BNE t2, x0, poll_loop       // Loop until busy clears
6. CPU: LW t3, RESULT_L(x0)         // Read lower 32 bits
7. CPU: LW t4, RESULT_H(x0)         // Read upper 32 bits
8. CPU: SW t3, result_addr(x0)      // Store result to memory
```

## Error Handling

### Reset Behavior

**CPU Reset** (rst_n = 0):
- Program Counter: 0x00000000
- Register File: All registers undefined (except x0 = 0)
- Control Signals: All deasserted
- Instruction Memory: Contents preserved
- Data Memory: Contents preserved

**Accelerator Reset** (rst_n = 0):
- FSM State: IDLE
- Status Flags: busy=0, done=0
- Configuration Registers: Undefined
- MAC Result: 0x0000000000000000

### Invalid Memory Access

**Out-of-Range Instruction Fetch**:
- Address >= 0x1000: Return NOP (0x00000013)
- Prevents execution of undefined instructions

**Out-of-Range Data Access**:
- Read: Return 0x00000000
- Write: Ignored, no side effects
- No exception raised (simplification for single-cycle design)

### Accelerator Error Conditions

**Zero Element Count**:
- FSM transitions IDLE → DONE immediately
- Result remains at previous value or reset value
- done flag asserted, busy never asserted

**Overflow Handling**:
- 64-bit accumulator handles most practical cases
- If overflow occurs: Result wraps (two's complement arithmetic)
- No overflow flag in this simplified design (future enhancement)

**Concurrent CPU Access During Computation**:
- CPU has priority for data memory access
- Accelerator stalls if CPU accesses memory during LOAD state
- Extends computation time but ensures correctness

## Testing Strategy

### Overall Verification Approach

This design uses a **dual testing strategy** combining **directed unit tests** with **randomized integration tests** and **formal assertions**. Property-based testing is not applicable to RTL hardware design, which requires waveform-based verification and functional coverage metrics.

**Testing Layers**:
1. **Unit Tests**: Verify each module in isolation with directed stimulus
2. **Integration Tests**: Verify CPU-accelerator interaction with realistic programs
3. **Randomized Tests**: Generate random instruction sequences and data to find corner cases
4. **Assertions**: Check protocol violations and invariants during simulation
5. **Coverage**: Track exercised functionality (instruction types, FSM states, register accesses)

### Why Property-Based Testing Does Not Apply

Property-based testing (PBT) is designed for pure software functions with clear input/output relationships. RTL hardware design verification requires different methodologies because:

1. **State and Timing**: Hardware has clock-dependent state machines and multi-cycle behaviors that don't fit PBT's functional model
2. **Waveform Analysis**: Verification requires observing signal transitions over time, not just input/output relationships
3. **Industry Practice**: Hardware uses directed tests, constrained-random verification, assertions (SVA), and coverage-driven verification
4. **Protocol Verification**: Interfaces have timing requirements and handshaking protocols better checked with assertions
5. **Synthesizability**: RTL must translate to gates; verification focuses on both functional correctness and physical realizability

**Appropriate Hardware Verification Techniques**:
- **Directed Tests**: Specific scenarios with known expected outputs
- **Constrained-Random Stimulus**: Generate legal random transactions within protocol rules
- **SystemVerilog Assertions (SVA)**: Check invariants and protocol rules continuously
- **Functional Coverage**: Measure which features have been exercised
- **Reference Models**: Software golden models for checking expected behavior

### Unit Test Strategy

**Test Harness Pattern**:
```systemverilog
module tb_<module_name>;
    // DUT signals
    logic clk, rst_n;
    // ... other signals
    
    // DUT instantiation
    <module_name> dut (...);
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;  // 10ns period = 100MHz
    
    // Test stimulus
    initial begin
        // Reset sequence
        rst_n = 0;
        #20 rst_n = 1;
        
        // Test cases
        test_case_1();
        test_case_2();
        
        // Report results
        $display("Tests completed: %0d passed, %0d failed", pass_count, fail_count);
        $finish;
    end
    
    // Assertion checking
    task check_equal(input logic [31:0] actual, expected, string msg);
        if (actual !== expected) begin
            $error("%s: Expected 0x%h, got 0x%h", msg, expected, actual);
            fail_count++;
        end else pass_count++;
    endtask
endmodule
```

**Module Test Coverage**:

| Module | Test Scenarios | Verification Focus |
|--------|----------------|-------------------|
| PC | Reset, increment, branch, jump | Address alignment, overflow |
| Instruction Memory | Sequential reads, address ranges | Initialization, word alignment |
| Data Memory | Byte/half/word R/W, write-read consistency | Access widths, coherency |
| Register File | x0 hardwiring, dual reads, write forwarding | Special register behavior |
| ALU | All 10 operations, edge cases (0, -1, max) | Arithmetic correctness |
| Immediate Gen | All 5 formats, sign extension | Bit field extraction |
| Control Unit | All opcode types, invalid opcodes | Signal generation |
| Branch Unit | All 6 branch types, boundary values | Condition evaluation |
| MAC Unit | Accumulate vs replace, signed multiplication | 64-bit precision |
| MAC FSM | State transitions, zero count, reset | FSM completeness |

### Integration Test Strategy

**Test Programs**:

1. **Basic Instruction Test** (`test_basic.s`):
   - Arithmetic: ADD, SUB, ADDI
   - Logical: AND, OR, XOR, ANDI, ORI, XORI
   - Shifts: SLL, SRL, SRA, SLLI, SRLI, SRAI
   - Comparisons: SLT, SLTU, SLTI, SLTIU
   - Memory: LW, SW
   - Verify results by storing to known memory locations

2. **Branch Test** (`test_branch.s`):
   - BEQ: taken and not-taken
   - BNE: taken and not-taken
   - BLT, BGE: positive, negative, zero operands
   - BLTU, BGEU: boundary values (0, 0xFFFFFFFF)
   - Verify by conditional stores indicating branch outcome

3. **Accelerator Test** (`test_accelerator.s`):
   ```assembly
   # Setup test vectors
   LI t0, 0x100          # Base address for array A
   LI t1, 0x200          # Base address for array B
   
   # Store test data
   LI t2, 2; SW t2, 0(t0)    # A[0] = 2
   LI t2, 3; SW t2, 4(t0)    # A[1] = 3
   LI t2, 4; SW t2, 8(t0)    # A[2] = 4
   
   LI t2, 5; SW t2, 0(t1)    # B[0] = 5
   LI t2, 6; SW t2, 4(t1)    # B[1] = 6
   LI t2, 7; SW t2, 8(t1)    # B[2] = 7
   
   # Expected: 2*5 + 3*6 + 4*7 = 10 + 18 + 28 = 56
   
   # Configure accelerator
   LI t3, 0x10000000     # Accelerator base
   SW t0, 4(t3)          # ADDR_A
   SW t1, 8(t3)          # ADDR_B
   LI t4, 3
   SW t4, 12(t3)         # COUNT = 3
   LI t4, 1
   SW t4, 0(t3)          # COMMAND = start
   
   poll_loop:
       LW t5, 16(t3)     # Read STATUS
       ANDI t5, t5, 1    # Check busy bit
       BNE t5, x0, poll_loop
   
   # Read result
   LW t6, 20(t3)         # RESULT_L
   LW t7, 24(t3)         # RESULT_H
   
   # Verify: t6 should be 56, t7 should be 0
   ```

4. **Edge Case Test** (`test_edge.s`):
   - Register x0 writes (verify always 0)
   - Memory alignment (word-aligned accesses)
   - Accelerator with count=0
   - Accelerator with count=1
   - Maximum positive and negative values

### Randomized Testing

**Random Instruction Generator** (`random_test_gen.py`):
```python
def generate_random_instruction():
    opcode = random.choice([R_TYPE, I_TYPE, S_TYPE, B_TYPE])
    rd = random.randint(0, 31)
    rs1 = random.randint(0, 31)
    rs2 = random.randint(0, 31)
    funct3 = random.randint(0, 7)
    funct7 = random.choice([0x00, 0x20])  # For R-type
    imm = random.randint(-2048, 2047)
    
    return encode_instruction(opcode, rd, rs1, rs2, funct3, funct7, imm)

def generate_test_program(num_instructions=1000):
    instructions = []
    for _ in range(num_instructions):
        instructions.append(generate_random_instruction())
    # Add termination sequence
    instructions.append(encode_infinite_loop())
    return instructions
```

**Reference Model** (`riscv_model.py`):
```python
class RISCVModel:
    def __init__(self):
        self.regs = [0] * 32
        self.mem = bytearray(4096)
        self.pc = 0
    
    def execute_instruction(self, instr):
        opcode = instr & 0x7F
        if opcode == R_TYPE:
            self.execute_r_type(instr)
        elif opcode == I_TYPE:
            self.execute_i_type(instr)
        # ... other instruction types
        
    def execute_r_type(self, instr):
        rd = (instr >> 7) & 0x1F
        rs1 = (instr >> 15) & 0x1F
        rs2 = (instr >> 20) & 0x1F
        funct3 = (instr >> 12) & 0x7
        funct7 = (instr >> 25) & 0x7F
        
        if funct3 == 0x0 and funct7 == 0x00:  # ADD
            result = self.regs[rs1] + self.regs[rs2]
        elif funct3 == 0x0 and funct7 == 0x20:  # SUB
            result = self.regs[rs1] - self.regs[rs2]
        # ... other operations
        
        if rd != 0:
            self.regs[rd] = result & 0xFFFFFFFF
```

**Randomized Test Configuration**:
- Iterations: 1000 random instruction sequences
- Instruction sequence length: 100-500 instructions per test
- Data randomization: Random initial register and memory values
- Comparison: DUT output vs reference model after each instruction

### Assertions

**Protocol Assertions** (inline in RTL modules):

```systemverilog
// In pc.sv
always @(posedge clk) begin
    assert property (@(posedge clk) pc_out[1:0] == 2'b00)
        else $error("PC not word-aligned: 0x%h", pc_out);
end

// In register_file.sv
always @(posedge clk) begin
    assert property (@(posedge clk) (rs1_addr == 0) |-> (rs1_data == 0))
        else $error("x0 not hardwired to zero");
end

// In mac_fsm.sv
property valid_state_transition;
    @(posedge clk) disable iff (!rst_n)
    (state == IDLE) |-> ##1 (state inside {IDLE, LOAD, DONE});
endproperty
assert property (valid_state_transition)
    else $error("Invalid FSM transition from IDLE");

// In data_memory.sv
assert property (@(posedge clk) mem_write |-> (addr[1:0] == 2'b00))
    else $warning("Unaligned memory write at 0x%h", addr);
```

**Invariant Assertions**:
```systemverilog
// Busy and done should never both be asserted
assert property (@(posedge clk) !(busy && done))
    else $error("Accelerator busy and done both asserted");

// In COMPUTE state, mac_enable should be asserted
assert property (@(posedge clk) (state == COMPUTE) |-> mac_enable)
    else $error("MAC not enabled during COMPUTE state");
```

### Functional Coverage

**Coverage Groups** (`coverage.sv`):

```systemverilog
covergroup cg_instructions @(posedge clk);
    opcode_cp: coverpoint instruction[6:0] {
        bins r_type = {7'b0110011};
        bins i_type = {7'b0010011};
        bins load   = {7'b0000011};
        bins store  = {7'b0100011};
        bins branch = {7'b1100011};
        bins jal    = {7'b1101111};
        bins jalr   = {7'b1100111};
        bins lui    = {7'b0110111};
        bins auipc  = {7'b0010111};
    }
    
    funct3_cp: coverpoint instruction[14:12];
    
    rd_cp: coverpoint instruction[11:7] {
        bins zero = {0};
        bins non_zero = {[1:31]};
    }
endgroup

covergroup cg_fsm_states @(posedge clk);
    state_cp: coverpoint current_state {
        bins idle = {IDLE};
        bins load = {LOAD};
        bins compute = {COMPUTE};
        bins done = {DONE};
    }
    
    transitions: coverpoint current_state {
        bins idle_to_load = (IDLE => LOAD);
        bins idle_to_done = (IDLE => DONE);
        bins load_to_compute = (LOAD => COMPUTE);
        bins compute_to_done = (COMPUTE => DONE);
        bins done_to_idle = (DONE => IDLE);
    }
endgroup

covergroup cg_memory_access @(posedge clk);
    mem_size_cp: coverpoint mem_size {
        bins byte = {2'b00};
        bins half = {2'b01};
        bins word = {2'b10};
    }
    
    mem_op_cp: coverpoint {mem_read, mem_write} {
        bins read  = {2'b10};
        bins write = {2'b01};
        bins idle  = {2'b00};
    }
endgroup
```

**Coverage Goals**:
- Instruction type coverage: 100% (all RV32I instructions)
- FSM state coverage: 100% (all states visited)
- FSM transition coverage: 100% (all valid transitions exercised)
- Register coverage: 100% (all 32 registers read and written)
- Memory access coverage: 100% (byte, half, word reads and writes)
- Branch outcome coverage: 100% (taken and not-taken for each branch type)

**Coverage Report Format**:
```
=== Functional Coverage Report ===
Instruction Types:     100.0% (9/9 bins)
  R-type:              Covered (142 hits)
  I-type:              Covered (238 hits)
  Load:                Covered (89 hits)
  Store:               Covered (76 hits)
  Branch:              Covered (124 hits)
  JAL:                 Covered (34 hits)
  JALR:                Covered (21 hits)
  LUI:                 Covered (18 hits)
  AUIPC:               Covered (12 hits)

FSM States:            100.0% (4/4 bins)
  IDLE:                Covered (345 hits)
  LOAD:                Covered (67 hits)
  COMPUTE:             Covered (89 hits)
  DONE:                Covered (23 hits)

FSM Transitions:       100.0% (5/5 bins)

Register Access:       100.0% (32/32 registers)

Memory Operations:     100.0% (3/3 sizes)

Overall Coverage:      100.0%
```

### Verification Environment Architecture

**Component Structure**:

```
┌─────────────────────────────────────────────────┐
│            Verification Environment             │
│                                                 │
│  ┌─────────────┐                               │
│  │  Test Suite │                               │
│  │  (tb_top.sv)│                               │
│  └──────┬──────┘                               │
│         │                                       │
│         v                                       │
│  ┌─────────────┐      ┌──────────────┐        │
│  │   Driver    │─────>│     DUT      │        │
│  │             │      │  (riscv_core │        │
│  │ - Generate  │      │   + mac_acc) │        │
│  │   stimulus  │      └──────┬───────┘        │
│  └─────────────┘             │                 │
│                               │                 │
│  ┌─────────────┐             │                 │
│  │   Monitor   │<────────────┘                 │
│  │             │                                │
│  │ - Observe   │                                │
│  │   outputs   │                                │
│  └──────┬──────┘                                │
│         │                                       │
│         v                                       │
│  ┌─────────────┐      ┌──────────────┐        │
│  │ Scoreboard  │      │   Reference  │        │
│  │             │<─────│    Model     │        │
│  │ - Compare   │      │              │        │
│  │   actual vs │      │ - Python ISS │        │
│  │   expected  │      └──────────────┘        │
│  └──────┬──────┘                               │
│         │                                       │
│         v                                       │
│  ┌─────────────┐                               │
│  │   Reporter  │                               │
│  │             │                               │
│  │ - Pass/Fail │                               │
│  │ - Coverage  │                               │
│  └─────────────┘                               │
└─────────────────────────────────────────────────┘
```

**Driver Responsibilities**:
- Load instruction memory from assembled program
- Initialize data memory with test vectors
- Apply reset sequence
- Generate clock stimulus
- Optionally inject random delays

**Monitor Responsibilities**:
- Capture instruction executed each cycle
- Capture register write data
- Capture memory transactions
- Capture accelerator state transitions
- Timestamp all transactions

**Scoreboard Responsibilities**:
- Receive monitored transactions
- Query reference model for expected behavior
- Compare actual vs expected
- Report mismatches with context (PC, cycle, values)
- Track pass/fail statistics

**Reference Model Responsibilities**:
- Implement RISC-V ISA semantics in Python
- Maintain shadow register file and memory
- Execute instructions in lockstep with DUT
- Provide expected outputs for comparison
- Implement MAC accelerator functional model

### Test Execution Procedure

**Compile and Run**:
```bash
# Compile single module test
make test MODULE=alu

# Run all unit tests
make test_all_units

# Run integration test
make test_integration PROGRAM=test_accelerator

# Run randomized test suite
make test_random ITERATIONS=1000

# Generate coverage report
make coverage_report
```

**Makefile Targets**:
```makefile
# Module compilation
rtl/%.sv:
	iverilog -g2012 -o sim/$*.vvp rtl/$*.sv tb/tb_$*.sv

# Module test execution
test_%:
	iverilog -g2012 -o sim/$*.vvp rtl/$*.sv tb/tb_$*.sv
	vvp sim/$*.vvp
	gtkwave sim/$*.vcd &

# Integration test
test_integration:
	python3 software/assembler.py software/$(PROGRAM).s -o sim/program.hex
	iverilog -g2012 -o sim/system.vvp rtl/*.sv tb/tb_system_top.sv
	vvp sim/system.vvp +program=sim/program.hex
	gtkwave sim/system.vcd &

# Coverage collection
coverage_report:
	vvp -M. -mcoverage sim/system.vvp
	coverage report -o coverage_report.txt
```

### Test Success Criteria

**Unit Tests**:
- All assertions pass
- All check_equal() calls pass
- Test prints "PASS" message
- No $error or $fatal messages in log

**Integration Tests**:
- Program executes to completion (no hangs)
- Final memory/register values match expected
- Accelerator result matches software calculation
- No protocol violations (assertion failures)

**Randomized Tests**:
- At least 95% of random tests pass
- All failures investigated and categorized
- Known limitations documented
- No assertion failures

**Coverage Goals**:
- Instruction type coverage: ≥ 90%
- FSM state coverage: 100%
- FSM transition coverage: 100%
- Register coverage: ≥ 90% (all registers touched)
- Memory operation coverage: 100%

## Software Components

### RISC-V Assembler (assembler.py)

**Purpose**: Translate RISC-V assembly to machine code hex format.

**Interface**:
```bash
python3 assembler.py input.s -o output.hex
```

**Features**:
- Label resolution for branches and jumps
- Pseudo-instruction expansion (LI, LA, MV, etc.)
- Data section handling (.data, .word directives)
- Error reporting with line numbers
- Symbol table generation

**Instruction Encoding Functions**:
```python
def encode_r_type(opcode, rd, rs1, rs2, funct3, funct7):
    return (funct7 << 25) | (rs2 << 20) | (rs1 << 15) | \
           (funct3 << 12) | (rd << 7) | opcode

def encode_i_type(opcode, rd, rs1, imm, funct3):
    imm = imm & 0xFFF  # 12-bit immediate
    return (imm << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode

def encode_s_type(opcode, rs1, rs2, imm, funct3):
    imm_11_5 = (imm >> 5) & 0x7F
    imm_4_0 = imm & 0x1F
    return (imm_11_5 << 25) | (rs2 << 20) | (rs1 << 15) | \
           (funct3 << 12) | (imm_4_0 << 7) | opcode

def encode_b_type(opcode, rs1, rs2, imm, funct3):
    imm_12 = (imm >> 12) & 0x1
    imm_10_5 = (imm >> 5) & 0x3F
    imm_4_1 = (imm >> 1) & 0xF
    imm_11 = (imm >> 11) & 0x1
    return (imm_12 << 31) | (imm_10_5 << 25) | (rs2 << 20) | \
           (rs1 << 15) | (funct3 << 12) | (imm_4_1 << 8) | (imm_11 << 7) | opcode
```

**Pseudo-Instruction Expansion**:
| Pseudo | Expansion | Description |
|--------|-----------|-------------|
| LI rd, imm | ADDI rd, x0, imm | Load immediate |
| MV rd, rs | ADDI rd, rs, 0 | Move register |
| NOT rd, rs | XORI rd, rs, -1 | Bitwise NOT |
| NEG rd, rs | SUB rd, x0, rs | Negate |
| J offset | JAL x0, offset | Jump |
| RET | JALR x0, ra, 0 | Return |

### Disassembler (disassembler.py)

**Purpose**: Convert machine code back to readable assembly for debugging.

**Interface**:
```bash
python3 disassembler.py program.hex -o program_disasm.s
```

**Features**:
- Decode all RV32I instructions
- Format with mnemonics and operands
- Show instruction addresses
- Identify invalid/unknown opcodes

### Sample Assembly Program (test_dot_product.s)

```assembly
# Dot product computation using MAC accelerator
# Computes: result = A[0]*B[0] + A[1]*B[1] + A[2]*B[2] + A[3]*B[3]

.data
array_a:  .word 10, 20, 30, 40     # A = [10, 20, 30, 40]
array_b:  .word 1, 2, 3, 4         # B = [1, 2, 3, 4]
result:   .word 0                  # Storage for result

.text
main:
    # Load array base addresses
    la t0, array_a                 # t0 = &A[0]
    la t1, array_b                 # t1 = &B[0]
    li t2, 4                       # t2 = element count
    
    # Configure accelerator
    li t3, 0x10000000              # t3 = accelerator base address
    sw t0, 4(t3)                   # ADDR_A = &A[0]
    sw t1, 8(t3)                   # ADDR_B = &B[0]
    sw t2, 12(t3)                  # COUNT = 4
    
    # Start computation
    li t4, 1
    sw t4, 0(t3)                   # COMMAND = 1 (start)
    
poll_status:
    lw t5, 16(t3)                  # Read STATUS register
    andi t5, t5, 1                 # Mask busy bit
    bne t5, x0, poll_status        # Loop while busy
    
    # Read result
    lw t6, 20(t3)                  # RESULT_L (lower 32 bits)
    lw t7, 24(t3)                  # RESULT_H (upper 32 bits)
    
    # Store result to memory
    la t8, result
    sw t6, 0(t8)
    
    # Infinite loop (halt simulation here)
end_loop:
    j end_loop

# Expected result: 10*1 + 20*2 + 30*3 + 40*4 = 10 + 40 + 90 + 160 = 300
```

**Memory Initialization Format** (program.hex):
```
00000297
00028293
00000317
00030313
00400393
10000e37
005e2223
006e2423
007e2623
00100e13
01ce2023
010e2283
0012f293
fe029ee3
014e2303
018e2383
00000e97
006ea023
0000006f
```

## Implementation Roadmap

### Phase 1: Project Structure (Requirements 1, 24)
- Create directory structure: `rtl/`, `tb/`, `sim/`, `docs/`, `software/`
- Write Makefile with compilation and simulation targets
- Create toolchain verification script
- Estimated effort: 2 hours

### Phase 2: CPU Modules (Requirements 2-9)
1. **Program Counter** (pc.sv + tb_pc.sv) - 1 hour
2. **Instruction Memory** (instruction_memory.sv + tb) - 1 hour
3. **Data Memory** (data_memory.sv + tb) - 2 hours
4. **Register File** (register_file.sv + tb) - 2 hours
5. **ALU** (alu.sv + tb) - 2 hours
6. **Immediate Generator** (immediate_gen.sv + tb) - 1.5 hours
7. **Control Unit** (control_unit.sv + tb) - 3 hours
8. **Branch Unit** (branch_unit.sv + tb) - 1.5 hours
9. **Core Integration** (riscv_core.sv + tb) - 4 hours
   - Estimated subtotal: 18 hours

### Phase 3: AI Accelerator (Requirements 11-14)
1. **MAC Unit** (mac_unit.sv + tb) - 2 hours
2. **Control FSM** (mac_fsm.sv + tb) - 3 hours
3. **Memory-Mapped Interface** (mac_accelerator.sv + tb) - 3 hours
4. **System Integration** (system_top.sv + tb) - 4 hours
   - Estimated subtotal: 12 hours

### Phase 4: Software Tools (Requirements 15)
1. **Assembler** (assembler.py) - 6 hours
2. **Disassembler** (disassembler.py) - 2 hours
3. **Test Programs** (assembly files) - 4 hours
   - Estimated subtotal: 12 hours

### Phase 5: Verification Infrastructure (Requirement 16)
1. **Base Testbench Class** - 3 hours
2. **Reference Model** (Python ISS) - 8 hours
3. **Scoreboard** - 3 hours
4. **Coverage Collector** - 2 hours
   - Estimated subtotal: 16 hours

### Phase 6: Directed Tests (Requirements 17-18)
1. **Module Tests** (one per module) - 12 hours
2. **Integration Tests** - 6 hours
3. **Edge Case Tests** - 4 hours
   - Estimated subtotal: 22 hours

### Phase 7: Randomized Tests (Requirements 19-21)
1. **Random Instruction Generator** - 4 hours
2. **Constrained-Random Tests** - 4 hours
3. **Assertions and Coverage** - 6 hours
   - Estimated subtotal: 14 hours

### Phase 8: Documentation (Requirement 22)
1. **README.md** - 2 hours
2. **Architecture Diagrams** (draw.io or Mermaid) - 3 hours
3. **User Guide** - 2 hours
   - Estimated subtotal: 7 hours

### Phase 9: Interview Preparation (Requirement 23)
1. **Technical Questions** - 4 hours
2. **Presentation Script** - 2 hours
3. **Portfolio Materials** - 2 hours
   - Estimated subtotal: 8 hours

**Total Estimated Effort**: 109 hours (~3 weeks of full-time work)

## Detailed Timing Diagrams

### Single-Cycle Instruction Execution

```
Clock    ┌───┐   ┌───┐   ┌───┐   ┌───┐   ┌───┐
         │   │   │   │   │   │   │   │   │   │
        ─┘   └───┘   └───┘   └───┘   └───┘   └───

PC       ────<0x00>─────<0x04>─────<0x08>─────<0x0C>────

Instr    ────<ADD>──────<LW>───────<SW>───────<BEQ>─────
         (fetched)   (fetched)   (fetched)   (fetched)

RegWrite ─────────────┬─────┬─────┬─────┬─────────────
                      │ ADD │     │     │
                      └─────┘     └─────┘

MemWrite ──────────────────────────┬─────┬─────────────
                                   │ SW  │
                                   └─────┘

Branch   ─────────────────────────────────┬─────┬───────
                                          │ BEQ │
                                          └─────┘
```

### CPU-Accelerator Interaction Timing

```
                CPU Activity                    │    Accelerator Activity
                                               │
Cycle 1:   SW addr_a, ADDR_A(x0)              │    IDLE state
           └─> Write 0x100 to ADDR_A reg      │    (waiting for start)
                                               │
Cycle 2:   SW addr_b, ADDR_B(x0)              │    IDLE state
           └─> Write 0x200 to ADDR_B reg      │
                                               │
Cycle 3:   SW count, COUNT(x0)                │    IDLE state
           └─> Write 4 to COUNT reg           │
                                               │
Cycle 4:   LI t0, 1                           │    IDLE state
                                               │
Cycle 5:   SW t0, COMMAND(x0)                 │    IDLE state
           └─> Trigger start signal            │
                                               │
Cycle 6:   LW t1, STATUS(x0)                  │    IDLE → LOAD transition
           └─> Read status: busy=1, done=0    │    └─> Start loading operands
                                               │
Cycle 7:   ANDI t2, t1, 0x01                  │    LOAD state
           └─> Check busy bit                  │    └─> Read A[0], B[0] from memory
                                               │
Cycle 8:   BNE t2, x0, poll_loop              │    LOAD state
           └─> Branch taken, loop back         │    └─> Read A[1], B[1] from memory
                                               │
...        (CPU loops, checking status)        │    LOAD state continues
                                               │    └─> Read A[2], B[2] from memory
                                               │
                                               │    LOAD state
                                               │    └─> Read A[3], B[3] from memory
                                               │
                                               │    LOAD → COMPUTE transition
                                               │
                                               │    COMPUTE state
                                               │    └─> MAC: result = 0 + A[0]*B[0]
                                               │
                                               │    COMPUTE state
                                               │    └─> MAC: result += A[1]*B[1]
                                               │
                                               │    COMPUTE state
                                               │    └─> MAC: result += A[2]*B[2]
                                               │
                                               │    COMPUTE state
                                               │    └─> MAC: result += A[3]*B[3]
                                               │
                                               │    COMPUTE → DONE transition
                                               │    └─> Assert done flag, clear busy
                                               │
Cycle N:   LW t1, STATUS(x0)                  │    DONE state
           └─> Read status: busy=0, done=1    │    └─> Result available
                                               │
Cycle N+1: ANDI t2, t1, 0x01                  │    DONE state
           └─> busy bit = 0                    │
                                               │
Cycle N+2: BNE t2, x0, poll_loop              │    DONE state
           └─> Branch NOT taken, exit loop     │
                                               │
Cycle N+3: LW t6, RESULT_L(x0)                │    DONE → IDLE transition
           └─> Read lower 32 bits of result    │    └─> Reading result triggers reset
                                               │
Cycle N+4: LW t7, RESULT_H(x0)                │    IDLE state
           └─> Read upper 32 bits of result    │    └─> Ready for next operation
```

### Memory Arbitration Timing

```
Clock         ┌───┐   ┌───┐   ┌───┐   ┌───┐
              │   │   │   │   │   │   │   │
             ─┘   └───┘   └───┘   └───┘   └───

CPU_Req      ────┬───────┬───────────────┬───────
             LW  │  SW   │     none      │  LW
                 └───────┘               └───────

Accel_Req    ────────────┬───────┬───────────────
                         │ Load  │ Load
                         │  A[0] │  B[0]
                         └───────┘

Mem_Grant    ────<CPU>───<CPU>───<Accel>─<CPU>───
             Priority to CPU, accelerator gets
             access only when CPU idle

Data_Out     ────<CPU────<CPU────<Accel──<CPU────
             data>  data>  data>   data>
```

## Build System Details

### Makefile Structure

```makefile
# Tool configuration
IVERILOG = iverilog
VVP = vvp
GTKWAVE = gtkwave
PYTHON = python3

# Directories
RTL_DIR = rtl
TB_DIR = tb
SIM_DIR = sim
SW_DIR = software
DOC_DIR = docs

# Source files
RTL_SRCS = $(wildcard $(RTL_DIR)/*.sv)
TB_SRCS = $(wildcard $(TB_DIR)/*.sv)

# Targets
.PHONY: all clean test_all test_% sim_%

all: verify_tools compile_all

# Toolchain verification
verify_tools:
	@echo "Verifying toolchain..."
	@which $(IVERILOG) || (echo "Error: Icarus Verilog not found"; exit 1)
	@which $(VVP) || (echo "Error: VVP not found"; exit 1)
	@which $(GTKWAVE) || (echo "Error: GTKWave not found"; exit 1)
	@which $(PYTHON) || (echo "Error: Python3 not found"; exit 1)
	@echo "All tools found!"

# Compile all modules
compile_all:
	@mkdir -p $(SIM_DIR)
	@echo "Compiling RTL modules..."
	@for file in $(RTL_SRCS); do \
		$(IVERILOG) -g2012 -I$(RTL_DIR) $$file -o $(SIM_DIR)/$$(basename $$file .sv).vvp; \
	done

# Test individual module
test_%:
	@echo "Testing module: $*"
	@$(IVERILOG) -g2012 -I$(RTL_DIR) \
		$(RTL_DIR)/$*.sv $(TB_DIR)/tb_$*.sv \
		-o $(SIM_DIR)/tb_$*.vvp
	@$(VVP) $(SIM_DIR)/tb_$*.vvp +vcd=$(SIM_DIR)/tb_$*.vcd
	@echo "Waveform saved to $(SIM_DIR)/tb_$*.vcd"

# Simulate with waveform viewing
sim_%:
	@$(MAKE) test_$*
	@$(GTKWAVE) $(SIM_DIR)/tb_$*.vcd &

# Assemble program
asm_%:
	@$(PYTHON) $(SW_DIR)/assembler.py $(SW_DIR)/$*.s \
		-o $(SIM_DIR)/$*.hex

# Integration test
test_integration: asm_test_dot_product
	@echo "Running integration test..."
	@$(IVERILOG) -g2012 -I$(RTL_DIR) \
		$(RTL_DIR)/*.sv $(TB_DIR)/tb_system_top.sv \
		-o $(SIM_DIR)/tb_system_top.vvp
	@$(VVP) $(SIM_DIR)/tb_system_top.vvp \
		+program=$(SIM_DIR)/test_dot_product.hex \
		+vcd=$(SIM_DIR)/system.vcd
	@$(GTKWAVE) $(SIM_DIR)/system.vcd &

# Run all unit tests
test_all_units:
	@echo "Running all unit tests..."
	@$(MAKE) test_pc
	@$(MAKE) test_instruction_memory
	@$(MAKE) test_data_memory
	@$(MAKE) test_register_file
	@$(MAKE) test_alu
	@$(MAKE) test_immediate_gen
	@$(MAKE) test_control_unit
	@$(MAKE) test_branch_unit
	@$(MAKE) test_mac_unit
	@$(MAKE) test_mac_fsm
	@echo "All unit tests completed!"

# Clean build artifacts
clean:
	@rm -rf $(SIM_DIR)/*.vvp $(SIM_DIR)/*.vcd $(SIM_DIR)/*.hex
	@echo "Cleaned simulation artifacts"

# Help
help:
	@echo "Available targets:"
	@echo "  make verify_tools       - Check toolchain installation"
	@echo "  make test_MODULE        - Test individual module"
	@echo "  make sim_MODULE         - Test module and open waveform"
	@echo "  make test_all_units     - Run all unit tests"
	@echo "  make test_integration   - Run integration test"
	@echo "  make asm_PROGRAM        - Assemble program to hex"
	@echo "  make clean              - Remove build artifacts"
```

### Directory Structure

```
riscv-ai-accelerator/
├── rtl/                          # RTL source files
│   ├── pc.sv
│   ├── instruction_memory.sv
│   ├── data_memory.sv
│   ├── register_file.sv
│   ├── alu.sv
│   ├── immediate_gen.sv
│   ├── control_unit.sv
│   ├── branch_unit.sv
│   ├── riscv_core.sv
│   ├── mac_unit.sv
│   ├── mac_fsm.sv
│   ├── mac_accelerator.sv
│   └── system_top.sv
│
├── tb/                           # Testbench files
│   ├── tb_pc.sv
│   ├── tb_instruction_memory.sv
│   ├── tb_data_memory.sv
│   ├── tb_register_file.sv
│   ├── tb_alu.sv
│   ├── tb_immediate_gen.sv
│   ├── tb_control_unit.sv
│   ├── tb_branch_unit.sv
│   ├── tb_riscv_core.sv
│   ├── tb_mac_unit.sv
│   ├── tb_mac_fsm.sv
│   ├── tb_mac_accelerator.sv
│   ├── tb_system_top.sv
│   └── coverage.sv               # Coverage collectors
│
├── sim/                          # Simulation outputs (generated)
│   ├── *.vvp                     # Compiled simulation executables
│   ├── *.vcd                     # Waveform files
│   └── *.hex                     # Assembled programs
│
├── software/                     # Software tools and programs
│   ├── assembler.py              # RISC-V assembler
│   ├── disassembler.py           # Disassembler
│   ├── reference_model.py        # ISA simulator
│   ├── test_basic.s              # Basic instruction tests
│   ├── test_branch.s             # Branch tests
│   ├── test_accelerator.s        # Accelerator tests
│   └── test_dot_product.s        # Dot product demo
│
├── docs/                         # Documentation
│   ├── README.md                  # Project overview
│   ├── architecture.md           # Architecture details
│   ├── build_guide.md            # Build instructions
│   ├── interview_prep.md         # Interview Q&A
│   └── diagrams/
│       ├── system_block.svg
│       ├── fsm_state.svg
│       └── timing_diagram.svg
│
├── Makefile                      # Build automation
└── .gitignore                    # Git ignore rules
```

## Interfaces Summary

### Module Port Summary Table

| Module | Inputs | Outputs | Clocked | Description |
|--------|--------|---------|---------|-------------|
| pc | clk, rst_n, branch_taken, branch_target | pc_out | Yes | Program counter register |
| instruction_memory | addr | instruction | No | Read-only instruction storage |
| data_memory | clk, rst_n, addr, write_data, mem_write, mem_read, mem_size | read_data | Yes | Read-write data storage |
| register_file | clk, rst_n, rs1_addr, rs2_addr, rd_addr, rd_data, reg_write | rs1_data, rs2_data | Yes | 32 GPRs |
| alu | operand_a, operand_b, alu_op | result, zero | No | Arithmetic/logic operations |
| immediate_gen | instruction, imm_type | immediate | No | Extract immediates |
| control_unit | opcode, funct3, funct7 | reg_write, mem_write, mem_read, mem_to_reg, alu_src, branch, jump, alu_op, imm_type | No | Control signal generation |
| branch_unit | rs1_data, rs2_data, funct3, branch | branch_taken | No | Branch condition evaluation |
| riscv_core | clk, rst_n, data_read, instruction | data_addr, data_write, data_mem_write, data_mem_read, data_mem_size, instr_addr | Yes | Complete CPU |
| mac_unit | clk, rst_n, operand_a, operand_b, accumulate_enable, mac_enable | result | Yes | Multiply-accumulate |
| mac_fsm | clk, rst_n, start, element_count, base_addr_a, base_addr_b | busy, done, mem_read_req, mac_enable, accumulate_en, read_addr_a, read_addr_b | Yes | Accelerator controller |
| mac_accelerator | clk, rst_n, cpu_addr, cpu_write_data, cpu_write_enable, cpu_read_enable, mem_read_data | cpu_read_data, reg_access, mem_addr, mem_read_req | Yes | Memory-mapped accelerator |
| system_top | clk, rst_n | (none - top level) | Yes | Full system integration |

## Design Constraints and Assumptions

### Constraints

1. **Single-Cycle Operation**: All instruction logic must complete within one clock cycle
2. **Word Alignment**: Instruction and data addresses must be word-aligned (4-byte boundaries)
3. **Memory Size**: 4KB instruction memory, 4KB data memory (configurable parameters)
4. **Instruction Set**: RV32I base only (no M, A, F, D extensions)
5. **No Exceptions**: Invalid instructions treated as NOPs, no trap handling
6. **No Cache**: Direct memory access, no cache hierarchy
7. **Synchronous Reset**: Active-low synchronous reset on all sequential elements
8. **Single Clock Domain**: All modules operate on same clock, no CDC (Clock Domain Crossing)

### Assumptions

1. **Instruction Memory Initialization**: Program loaded before simulation start via $readmemh
2. **Data Memory Initialization**: Can be initialized via $readmemh for test data
3. **Accelerator Usage**: CPU software responsible for correct accelerator configuration
4. **Memory Arbitration**: CPU has implicit priority; accelerator must tolerate stalls
5. **Overflow Handling**: 64-bit accumulator sufficient; no saturation or overflow detection
6. **Waveform Viewing**: Designer/verifier will use GTKWave or equivalent for debug
7. **Test Environment**: Icarus Verilog or Verilator for simulation
8. **Platform**: Development on Linux/macOS with standard GNU toolchain

### Simplifications (vs Production Design)

1. **No Pipeline**: Single-cycle limits clock frequency but simplifies verification
2. **No Hazard Detection**: Not needed in single-cycle architecture
3. **No Interrupts**: Polling-based accelerator status checking only
4. **No DMA**: Accelerator reads from memory under FSM control, not true DMA
5. **No Virtual Memory**: Physical addresses only, no MMU/TLB
6. **No Debug Interface**: No JTAG or debug module
7. **No Power Management**: All modules always powered and clocked

## Extension Opportunities

### Future Enhancements

1. **Pipeline Implementation**: Convert to 5-stage pipeline (F-D-E-M-W) for higher frequency
2. **Additional Accelerators**: FFT, matrix multiplication, convolution
3. **Enhanced MAC**: Support for floating-point operations (FP32)
4. **Interrupt Controller**: Add interrupt support for accelerator completion
5. **DMA Controller**: True DMA for bulk memory transfers
6. **Cache Hierarchy**: Add I-cache and D-cache for performance
7. **RV32M Extension**: Hardware multiply/divide instructions
8. **AXI Interfaces**: Replace simple memory interfaces with industry-standard AXI4
9. **UVM Verification**: Upgrade testbench to UVM methodology
10. **FPGA Synthesis**: Target FPGA (Xilinx/Intel) with synthesis constraints

### Educational Extensions

1. **Pipeline Hazards**: Add forwarding and stall logic in pipelined version
2. **Branch Prediction**: Implement simple static or dynamic predictor
3. **Performance Counters**: Add cycle counters, instruction counters, cache miss counters
4. **Debugger Integration**: Add GDB stub for interactive debugging
5. **Operating System**: Port embedded RTOS (FreeRTOS, Zephyr) to the processor

## Risk Analysis

### Technical Risks

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Toolchain compatibility issues | High | Medium | Verify tools early, use standard SystemVerilog constructs |
| Timing closure in single-cycle design | Medium | Low | Use combinational assertions to verify critical paths |
| Memory arbitration bugs | High | Medium | Extensive testing of concurrent CPU/accelerator access |
| FSM deadlock scenarios | High | Low | Formal verification of FSM, timeout assertions |
| Instruction encoding errors | High | Medium | Cross-check assembler with RISC-V spec, use reference ISA simulator |
| Verification coverage gaps | Medium | Medium | Track coverage metrics, add directed tests for uncovered areas |
| Integration issues between modules | High | Medium | Incremental integration with testing at each step |

### Schedule Risks

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Underestimated verification effort | High | High | Allocate 40% of time to verification, start testing early |
| Tool learning curve | Medium | Medium | Complete tool tutorials before starting implementation |
| Debugging time for complex bugs | High | Medium | Use modular testing to isolate issues quickly |
| Documentation takes longer than expected | Low | Medium | Write documentation incrementally as modules complete |

## Glossary of Terms

- **Combinational Logic**: Logic with no memory elements; outputs depend only on current inputs
- **Sequential Logic**: Logic with memory (flip-flops/registers); outputs depend on clock and inputs
- **Single-Cycle Processor**: CPU architecture executing one instruction per clock cycle
- **Datapath**: Collection of functional units (ALU, registers, muxes) that process data
- **Control Path**: Logic generating control signals to coordinate datapath operations
- **Memory-Mapped I/O**: Technique where peripherals accessed using load/store instructions to special addresses
- **FSM (Finite State Machine)**: Sequential logic with discrete states and defined transitions
- **MAC (Multiply-Accumulate)**: Operation computing product + accumulator in one step
- **ISA (Instruction Set Architecture)**: Abstract interface defining instructions, registers, memory model
- **RTL (Register Transfer Level)**: Hardware description abstraction describing data movement between registers
- **Testbench**: Simulation environment that instantiates and tests a design module
- **DUT (Design Under Test)**: Module being verified in a testbench
- **Waveform**: Time-series visualization of signal values during simulation
- **VCD (Value Change Dump)**: File format storing waveform data
- **Assertion**: Declarative statement checking property holds during simulation
- **Coverage**: Metric measuring exercised design functionality
- **Reference Model**: Software implementation providing expected behavior for comparison

## References

1. **RISC-V Specifications**:
   - RISC-V ISA Specification (Volume 1: User-Level ISA, Version 20191213)
   - https://riscv.org/technical/specifications/

2. **Computer Architecture Textbooks**:
   - "Computer Organization and Design RISC-V Edition" by Patterson & Hennessy
   - "Digital Design and Computer Architecture RISC-V Edition" by Harris & Harris

3. **SystemVerilog Resources**:
   - IEEE 1800-2017 SystemVerilog Standard
   - "SystemVerilog for Verification" by Chris Spear

4. **Verification Methodologies**:
   - "Writing Testbenches: Functional Verification of HDL Models" by Janick Bergeron
   - "SystemVerilog Assertions Handbook" by Ben Cohen

5. **Tools Documentation**:
   - Icarus Verilog: http://iverilog.icarus.com/
   - Verilator: https://www.veripool.org/verilator/
   - GTKWave: http://gtkwave.sourceforge.net/

6. **MAC Accelerator Design**:
   - "High-Performance Hardware Accelerators" - various IEEE papers
   - Industry accelerator architectures (Google TPU, NVIDIA Tensor Cores for reference)

## Revision History

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2024-01-XX | Design Team | Initial design document |
| 1.1 | 2024-01-XX | Design Team | Added timing diagrams and interface specifications |
| 1.2 | 2024-01-XX | Design Team | Completed verification strategy section |

---

**Document Status**: Draft for Review
**Approval Required**: Architecture Review, Verification Lead
**Next Steps**: Begin Phase 1 implementation (project structure and toolchain setup)
