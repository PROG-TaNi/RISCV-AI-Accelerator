# Requirements Document

## Introduction

This document specifies requirements for a complete RISC-V Single Cycle Processor with Memory-Mapped AI Accelerator and SystemVerilog Verification Environment. The system implements a 32-bit RISC-V RV32I instruction set processor that offloads compute-intensive operations to a hardware MAC (Multiply-Accumulate) accelerator through memory-mapped I/O. The design targets educational and interview preparation purposes while maintaining industry-quality practices.

## Glossary

- **CPU**: The RISC-V single-cycle processor core
- **MAC_Accelerator**: Hardware multiply-accumulate unit for dot product computation
- **Instruction_Memory**: Read-only memory storing RISC-V machine code
- **Data_Memory**: Read-write memory for program data
- **Register_File**: 32 general-purpose RISC-V registers (x0-x31)
- **ALU**: Arithmetic Logic Unit performing arithmetic and logical operations
- **Control_Unit**: Decoder generating control signals from instruction opcodes
- **PC**: Program Counter tracking current instruction address
- **Memory_Map**: Address-based interface between CPU and MAC_Accelerator
- **FSM**: Finite State Machine controlling accelerator operation
- **Verification_Environment**: SystemVerilog testbench infrastructure
- **Waveform**: VCD or FST file showing signal transitions over time
- **Testbench**: Self-checking simulation harness for module verification
- **Scoreboard**: Verification component comparing actual vs expected results
- **Coverage**: Metric tracking exercised functionality during verification
- **Synthesizable**: RTL code that can be converted to hardware gates

## Requirements

### Requirement 1: Project Structure and Build System

**User Story:** As a developer, I want a clean project structure with build automation, so that I can compile and simulate modules efficiently.

#### Acceptance Criteria

1. THE Project SHALL organize source files into rtl/, tb/, sim/, docs/, and software/ directories
2. THE Build_System SHALL compile individual SystemVerilog modules using Icarus Verilog or Verilator
3. WHEN a module is compiled, THE Build_System SHALL report syntax errors with file and line numbers
4. THE Build_System SHALL generate waveform files in VCD or FST format during simulation
5. THE Project SHALL include a Makefile or build script automating compilation and simulation
6. FOR ALL modules, building then simulating then re-building SHALL produce consistent results (idempotence property)

---

### Requirement 2: Program Counter Module

**User Story:** As a CPU designer, I want a program counter that tracks instruction addresses, so that the processor can fetch sequential instructions.

#### Acceptance Criteria

1. THE PC SHALL increment by 4 bytes on each clock cycle when not branching
2. WHEN a branch or jump instruction executes, THE PC SHALL load the target address
3. WHEN reset is asserted, THE PC SHALL initialize to address 0x00000000
4. THE PC SHALL output a 32-bit address value
5. FOR ALL clock cycles, the PC value SHALL be word-aligned (bits [1:0] = 00)

---

### Requirement 3: Instruction Memory Module

**User Story:** As a CPU designer, I want read-only instruction memory, so that the processor can fetch RISC-V instructions.

#### Acceptance Criteria

1. WHEN the CPU provides an address, THE Instruction_Memory SHALL return the 32-bit instruction within one clock cycle
2. THE Instruction_Memory SHALL initialize from a memory image file at simulation start
3. THE Instruction_Memory SHALL support at least 1024 instruction words (4KB)
4. WHEN the address is word-aligned, THE Instruction_Memory SHALL return valid instruction data
5. THE Instruction_Memory SHALL ignore write attempts (read-only behavior)

---

### Requirement 4: Data Memory Module

**User Story:** As a CPU designer, I want read-write data memory, so that programs can store and load variables.

#### Acceptance Criteria

1. WHEN a read operation is requested, THE Data_Memory SHALL return data within one clock cycle
2. WHEN a write operation is requested with write_enable asserted, THE Data_Memory SHALL store data on the next clock edge
3. THE Data_Memory SHALL support byte, halfword, and word access widths
4. THE Data_Memory SHALL support at least 1024 words (4KB) of storage
5. WHEN reset is asserted, THE Data_Memory SHALL preserve stored values (reset does not clear memory)
6. FOR ALL addresses, reading immediately after writing to the same address SHALL return the written value (write-read coherence)

---

### Requirement 5: Register File Module

**User Story:** As a CPU designer, I want a RISC-V register file, so that the processor can store intermediate computation results.

#### Acceptance Criteria

1. THE Register_File SHALL provide 32 general-purpose registers (x0 through x31)
2. THE Register_File SHALL hardwire register x0 to constant value 0
3. WHEN two read ports are accessed, THE Register_File SHALL return both register values combinationally
4. WHEN write_enable is asserted, THE Register_File SHALL write data to the destination register on the clock edge
5. WHEN x0 is written, THE Register_File SHALL discard the write and maintain x0 = 0
6. FOR ALL registers except x0, writing a value then reading SHALL return that value (write-read consistency)

---

### Requirement 6: Arithmetic Logic Unit

**User Story:** As a CPU designer, I want an ALU that performs arithmetic and logical operations, so that the processor can execute computational instructions.

#### Acceptance Criteria

1. THE ALU SHALL support operations: ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU
2. WHEN an ADD operation is selected, THE ALU SHALL output the sum of two operands
3. WHEN a SUB operation is selected, THE ALU SHALL output the difference of two operands
4. WHEN a shift operation is selected, THE ALU SHALL shift by the amount specified in the lower 5 bits of the operand
5. THE ALU SHALL compute all outputs combinationally (no clock edge required)
6. FOR ALL operations, ALU(A, B, op) SHALL produce mathematically correct results according to RISC-V specification

---

### Requirement 7: Immediate Generator

**User Story:** As a CPU designer, I want immediate value extraction, so that the processor can decode instruction-encoded constants.

#### Acceptance Criteria

1. WHEN an I-type instruction is decoded, THE Immediate_Generator SHALL extract bits [31:20] and sign-extend to 32 bits
2. WHEN an S-type instruction is decoded, THE Immediate_Generator SHALL extract bits [31:25, 11:7] and sign-extend to 32 bits
3. WHEN a B-type instruction is decoded, THE Immediate_Generator SHALL extract bits [31, 7, 30:25, 11:8], shift left by 1, and sign-extend
4. WHEN a U-type instruction is decoded, THE Immediate_Generator SHALL extract bits [31:12] and zero-fill lower 12 bits
5. WHEN a J-type instruction is decoded, THE Immediate_Generator SHALL extract bits [31, 19:12, 20, 30:21], shift left by 1, and sign-extend
6. THE Immediate_Generator SHALL operate combinationally
7. FOR ALL instruction types, extracting immediate then using in ALU SHALL produce correct instruction semantics (format consistency)

---

### Requirement 8: Control Unit

**User Story:** As a CPU designer, I want control signal generation, so that the processor can coordinate datapath operations for each instruction type.

#### Acceptance Criteria

1. WHEN an R-type instruction is decoded, THE Control_Unit SHALL assert ALU operation signals and register write enable
2. WHEN an I-type instruction is decoded, THE Control_Unit SHALL select immediate operand and appropriate ALU operation
3. WHEN a load instruction is decoded, THE Control_Unit SHALL assert memory read and register write enable
4. WHEN a store instruction is decoded, THE Control_Unit SHALL assert memory write enable
5. WHEN a branch instruction is decoded, THE Control_Unit SHALL enable branch condition evaluation
6. WHEN an invalid opcode is decoded, THE Control_Unit SHALL deassert all control signals
7. THE Control_Unit SHALL decode instructions combinationally based on opcode field [6:0]

---

### Requirement 9: Branch Unit

**User Story:** As a CPU designer, I want branch condition evaluation, so that the processor can execute conditional control flow instructions.

#### Acceptance Criteria

1. WHEN a BEQ instruction executes with equal operands, THE Branch_Unit SHALL assert the branch_taken signal
2. WHEN a BNE instruction executes with unequal operands, THE Branch_Unit SHALL assert the branch_taken signal
3. WHEN a BLT instruction executes with first operand less than second (signed), THE Branch_Unit SHALL assert branch_taken
4. WHEN a BGE instruction executes with first operand greater or equal (signed), THE Branch_Unit SHALL assert branch_taken
5. WHEN a BLTU instruction executes with first operand less than second (unsigned), THE Branch_Unit SHALL assert branch_taken
6. WHEN a BGEU instruction executes with first operand greater or equal (unsigned), THE Branch_Unit SHALL assert branch_taken
7. THE Branch_Unit SHALL evaluate conditions combinationally

---

### Requirement 10: RISC-V Core Integration

**User Story:** As a CPU designer, I want integrated single-cycle processor core, so that RISC-V instructions execute correctly.

#### Acceptance Criteria

1. THE CPU SHALL fetch one instruction per clock cycle from Instruction_Memory
2. THE CPU SHALL decode and execute the instruction within the same cycle
3. WHEN a register-writing instruction completes, THE CPU SHALL update the destination register before the next cycle
4. WHEN a branch is taken, THE CPU SHALL fetch from the branch target on the next cycle
5. WHEN reset is asserted, THE CPU SHALL initialize PC to 0 and begin execution from address 0
6. THE CPU SHALL implement at least the RV32I base instruction set (excluding ECALL/EBREAK)
7. FOR ALL instruction sequences, executing them SHALL produce results consistent with RISC-V specification semantics (architectural compliance)

---

### Requirement 11: MAC Unit

**User Story:** As an accelerator designer, I want a multiply-accumulate unit, so that the accelerator can perform vector dot products efficiently.

#### Acceptance Criteria

1. WHEN operands A and B are provided, THE MAC_Unit SHALL compute A × B + accumulated_value
2. THE MAC_Unit SHALL complete multiplication and accumulation within one clock cycle
3. THE MAC_Unit SHALL support 32-bit signed integer operands
4. WHEN accumulate_enable is asserted, THE MAC_Unit SHALL add product to accumulator
5. WHEN accumulate_enable is deasserted, THE MAC_Unit SHALL replace accumulator with product
6. THE MAC_Unit SHALL output a 64-bit accumulated result to handle overflow

---

### Requirement 12: Accelerator Control FSM

**User Story:** As an accelerator designer, I want a state machine controlling accelerator operation, so that the CPU can initiate and monitor computations.

#### Acceptance Criteria

1. THE FSM SHALL implement states: IDLE, LOAD, COMPUTE, DONE
2. WHEN in IDLE state and start command is received, THE FSM SHALL transition to LOAD state
3. WHEN in LOAD state, THE FSM SHALL read operands from configured memory addresses
4. WHEN all operands are loaded, THE FSM SHALL transition to COMPUTE state
5. WHEN in COMPUTE state, THE FSM SHALL perform MAC operations for the configured element count
6. WHEN computation completes, THE FSM SHALL transition to DONE state and assert done flag
7. WHEN in DONE state and result is read, THE FSM SHALL transition to IDLE state
8. THE FSM SHALL assert busy flag in LOAD, COMPUTE, and DONE states

---

### Requirement 13: Memory-Mapped Accelerator Interface

**User Story:** As a system architect, I want memory-mapped accelerator control, so that the CPU can configure and operate the accelerator through standard load/store instructions.

#### Acceptance Criteria

1. THE Memory_Map SHALL decode accelerator registers at base address 0x10000000
2. WHEN the CPU writes to offset 0x00, THE Memory_Map SHALL store the command value
3. WHEN the CPU writes to offset 0x04, THE Memory_Map SHALL store the operand A base address
4. WHEN the CPU writes to offset 0x08, THE Memory_Map SHALL store the operand B base address
5. WHEN the CPU writes to offset 0x0C, THE Memory_Map SHALL store the element count
6. WHEN the CPU reads from offset 0x10, THE Memory_Map SHALL return the status register (busy and done flags)
7. WHEN the CPU reads from offset 0x14, THE Memory_Map SHALL return the lower 32 bits of accumulated result
8. WHEN the CPU reads from offset 0x18, THE Memory_Map SHALL return the upper 32 bits of accumulated result
9. WHEN the CPU writes command value 0x01, THE Memory_Map SHALL initiate accelerator operation
10. FOR ALL register addresses, writing a value then reading SHALL return that value except for read-only status register (register access consistency)

---

### Requirement 14: Accelerator Integration with CPU

**User Story:** As a system architect, I want the accelerator integrated with the CPU memory bus, so that both can access data memory and memory-mapped registers.

#### Acceptance Criteria

1. WHEN the CPU accesses addresses below 0x10000000, THE System SHALL route requests to Data_Memory
2. WHEN the CPU accesses addresses at or above 0x10000000, THE System SHALL route requests to MAC_Accelerator registers
3. THE System SHALL ensure the accelerator reads operands from Data_Memory during LOAD state
4. WHEN both CPU and accelerator access memory simultaneously, THE System SHALL arbitrate access with CPU priority
5. THE System SHALL maintain data coherency between CPU and accelerator memory views

---

### Requirement 15: RISC-V Assembly Parser and Program

**User Story:** As a software developer, I want to parse RISC-V assembly, so that I can convert assembly instructions to machine code.

#### Acceptance Criteria

1. WHEN a valid RISC-V assembly file is provided, THE Parser SHALL convert it to 32-bit machine code instructions
2. WHEN an instruction uses a label, THE Parser SHALL resolve the label to the correct address offset
3. THE Parser SHALL support assembler directives for data initialization (.data, .word)
4. THE Pretty_Printer SHALL format machine code back into readable assembly format
5. FOR ALL valid assembly programs, parsing then pretty-printing then parsing SHALL produce equivalent machine code (round-trip property)
6. THE Program SHALL load vector operands from data memory into accelerator configuration registers
7. THE Program SHALL write command 0x01 to start accelerator computation
8. THE Program SHALL poll status register until busy flag clears
9. THE Program SHALL read result from result registers and store to data memory

---

### Requirement 16: Verification Environment Architecture

**User Story:** As a verification engineer, I want a structured verification environment, so that I can systematically verify processor and accelerator functionality.

#### Acceptance Criteria

1. THE Verification_Environment SHALL include driver, monitor, scoreboard, reference model, and checker components
2. THE Driver SHALL generate stimulus transactions and drive them to the DUT (Design Under Test)
3. THE Monitor SHALL observe DUT outputs and convert to transaction objects
4. THE Scoreboard SHALL compare monitored transactions against reference model predictions
5. THE Reference_Model SHALL compute expected behavior for each transaction
6. THE Checker SHALL verify protocol compliance and timing constraints
7. THE Verification_Environment SHALL report mismatches with transaction details and timestamps

---

### Requirement 17: Module-Level Testbenches

**User Story:** As a verification engineer, I want individual testbenches for each module, so that I can verify correctness in isolation before integration.

#### Acceptance Criteria

1. THE Testbench SHALL instantiate the module under test and drive all input ports
2. THE Testbench SHALL check module outputs against expected values
3. WHEN a mismatch is detected, THE Testbench SHALL report the error with signal names and values
4. WHEN all checks pass, THE Testbench SHALL print a success message
5. THE Testbench SHALL generate waveform files for debugging
6. FOR ALL modules, the testbench SHALL exercise all input combinations or representative samples (coverage target)

---

### Requirement 18: Directed Tests

**User Story:** As a verification engineer, I want directed test scenarios, so that I can verify specific functionality and corner cases.

#### Acceptance Criteria

1. THE Directed_Test SHALL verify basic instruction execution (ADD, SUB, AND, OR, XOR)
2. THE Directed_Test SHALL verify load and store operations with various alignments
3. THE Directed_Test SHALL verify branch instructions with taken and not-taken conditions
4. THE Directed_Test SHALL verify accelerator configuration, execution, and result retrieval
5. THE Directed_Test SHALL verify edge cases: register x0 behavior, overflow handling, reset behavior
6. WHEN a directed test completes, THE Test SHALL report pass or fail status

---

### Requirement 19: Randomized Tests

**User Story:** As a verification engineer, I want randomized stimulus generation, so that I can discover corner cases not covered by directed tests.

#### Acceptance Criteria

1. THE Randomized_Test SHALL generate random instruction sequences with valid encodings
2. THE Randomized_Test SHALL generate random data values for memory and registers
3. THE Randomized_Test SHALL generate random accelerator configurations (operand addresses, element counts)
4. THE Randomized_Test SHALL run for a configurable number of iterations (minimum 1000)
5. THE Reference_Model SHALL predict expected behavior for each random stimulus
6. WHEN actual behavior differs from reference model, THE Test SHALL report the mismatch
7. FOR ALL random instruction sequences, execution SHALL eventually terminate without hanging (liveness property)

---

### Requirement 20: Assertions and Coverage

**User Story:** As a verification engineer, I want assertions and coverage metrics, so that I can track verification completeness and catch protocol violations.

#### Acceptance Criteria

1. THE Testbench SHALL include assertions checking protocol rules (valid opcodes, address alignment, state transitions)
2. WHEN an assertion violation occurs, THE Simulator SHALL halt and report the assertion message
3. THE Coverage_Collector SHALL track instruction type coverage (R-type, I-type, S-type, B-type, U-type, J-type)
4. THE Coverage_Collector SHALL track accelerator state coverage (IDLE, LOAD, COMPUTE, DONE)
5. THE Coverage_Collector SHALL track register access coverage (all 32 registers read and written)
6. WHEN simulation completes, THE Testbench SHALL report coverage percentages
7. THE Project SHALL achieve at least 90% functional coverage before sign-off

---

### Requirement 21: Integration Tests

**User Story:** As a verification engineer, I want full system integration tests, so that I can verify CPU and accelerator work correctly together.

#### Acceptance Criteria

1. THE Integration_Test SHALL load a complete RISC-V program with accelerator invocation
2. THE Integration_Test SHALL verify instruction fetch and execution throughout program execution
3. THE Integration_Test SHALL verify CPU configures accelerator registers correctly
4. THE Integration_Test SHALL verify accelerator FSM transitions through IDLE → LOAD → COMPUTE → DONE
5. THE Integration_Test SHALL verify accelerator reads operands from correct data memory addresses
6. THE Integration_Test SHALL verify accelerator computes correct dot product result
7. THE Integration_Test SHALL verify CPU reads result correctly from result registers
8. THE Integration_Test SHALL verify busy and done flags transition correctly
9. THE Integration_Test SHALL verify system behavior under reset
10. THE Integration_Test SHALL verify handling of invalid memory accesses and overflow conditions

---

### Requirement 22: Documentation and Diagrams

**User Story:** As a project reviewer, I want comprehensive documentation, so that I can understand the architecture and build the project.

#### Acceptance Criteria

1. THE Documentation SHALL include a README.md with project overview and build instructions
2. THE Documentation SHALL include architecture block diagram showing CPU, accelerator, and memory interconnections
3. THE Documentation SHALL include FSM state diagram for accelerator control
4. THE Documentation SHALL include timing diagram showing CPU-accelerator interaction sequence
5. THE Documentation SHALL include memory map table listing all accelerator registers and addresses
6. THE Documentation SHALL include folder structure description
7. THE Documentation SHALL include simulation commands for all modules and integration tests

---

### Requirement 23: Interview Preparation Materials

**User Story:** As a job candidate, I want interview preparation materials, so that I can effectively present this project to interviewers.

#### Acceptance Criteria

1. THE Materials SHALL include 50 technical interview questions with detailed answers covering processor architecture, accelerator design, and verification
2. THE Materials SHALL include project explanation script suitable for a 5-minute interview presentation
3. THE Materials SHALL include resume bullet points highlighting key achievements and technologies
4. THE Materials SHALL include GitHub repository description optimized for technical recruiters
5. THE Materials SHALL include LinkedIn project description emphasizing skills and outcomes

---

### Requirement 24: Toolchain and Build Verification

**User Story:** As a developer, I want toolchain verification, so that I can confirm all required tools are installed and working correctly.

#### Acceptance Criteria

1. THE Build_System SHALL verify Icarus Verilog or Verilator installation
2. THE Build_System SHALL verify waveform viewer installation (GTKWave or similar)
3. WHEN a tool is missing, THE Build_System SHALL report which tool is missing and where to obtain it
4. THE Build_System SHALL compile a simple test module to verify toolchain functionality
5. WHEN toolchain verification succeeds, THE Build_System SHALL report success and tool versions

---

### Requirement 25: Error Handling and Reset Behavior

**User Story:** As a system designer, I want robust error handling and reset behavior, so that the system can recover from errors and initialize correctly.

#### Acceptance Criteria

1. WHEN reset is asserted, THE CPU SHALL initialize PC to 0, clear control signals, and prepare for execution
2. WHEN reset is asserted, THE MAC_Accelerator SHALL transition to IDLE state and clear status flags
3. WHEN an invalid memory address is accessed, THE System SHALL return zero data and log an error
4. WHEN accelerator computation overflows 64-bit result, THE System SHALL saturate to maximum value and set overflow flag
5. WHEN accelerator is started with zero element count, THE System SHALL immediately transition to DONE state
6. THE System SHALL never enter an unrecoverable state requiring power cycle (no deadlock property)
