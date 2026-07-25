# Tasks

## Phase 1: Project Setup

### Task 1.1: Create Project Directory Structure
**Status:** not_started
**Description:** Create organized folder structure for RTL, testbenches, simulation outputs, documentation, and software tools.

#### Subtasks:
- [ ] Create rtl/ directory for SystemVerilog modules
- [ ] Create tb/ directory for testbenches
- [ ] Create sim/ directory for simulation outputs
- [ ] Create docs/ directory for documentation
- [ ] Create software/ directory for assembler and test programs

---

### Task 1.2: Create Makefile Build System
**Status:** not_started
**Description:** Create comprehensive Makefile with targets for compilation, simulation, testing, and waveform generation.

#### Subtasks:
- [ ] Add tool configuration variables (IVERILOG, VVP, GTKWAVE, PYTHON)
- [ ] Add directory path variables
- [ ] Create verify_tools target to check toolchain installation
- [ ] Create compile_all target for batch compilation
- [ ] Create test_% target for individual module testing
- [ ] Create sim_% target for testing with waveform viewing
- [ ] Create asm_% target for assembly compilation
- [ ] Create test_integration target
- [ ] Create test_all_units target
- [ ] Create clean target
- [ ] Create help target

---

### Task 1.3: Verify Toolchain Installation
**Status:** not_started
**Description:** Check that all required tools are installed and report versions.

#### Subtasks:
- [ ] Check for Icarus Verilog (iverilog) or Verilator
- [ ] Check for VVP simulator
- [ ] Check for GTKWave waveform viewer
- [ ] Check for Python 3
- [ ] Report tool versions
- [ ] Create simple test module to verify compilation works

---

## Phase 2: CPU Core Modules

### Task 2.1: Implement Program Counter Module
**Status:** not_started
**Description:** Implement pc.sv with reset, increment, and branch target loading functionality.

#### Subtasks:
- [ ] Create rtl/pc.sv with module interface
- [ ] Implement reset logic (initialize to 0x00000000)
- [ ] Implement increment logic (pc + 4)
- [ ] Implement branch target loading
- [ ] Ensure word alignment (bits [1:0] = 00)
- [ ] Create tb/tb_pc.sv testbench
- [ ] Test reset functionality
- [ ] Test sequential increment
- [ ] Test branch target loading
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 2.2: Implement Instruction Memory Module
**Status:** not_started
**Description:** Implement instruction_memory.sv with read-only access and memory initialization.

#### Subtasks:
- [ ] Create rtl/instruction_memory.sv with parameterized depth
- [ ] Implement combinational read logic
- [ ] Add $readmemh initialization
- [ ] Handle out-of-range addresses (return NOP)
- [ ] Create tb/tb_instruction_memory.sv testbench
- [ ] Test sequential reads
- [ ] Test word-aligned address handling
- [ ] Test out-of-range addresses
- [ ] Test memory initialization
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 2.3: Implement Data Memory Module
**Status:** not_started
**Description:** Implement data_memory.sv with read/write access and multiple access widths.

#### Subtasks:
- [ ] Create rtl/data_memory.sv with parameterized depth
- [ ] Implement write logic (synchronous, on clock edge)
- [ ] Implement read logic (combinational)
- [ ] Support byte access (mem_size = 00)
- [ ] Support halfword access (mem_size = 01)
- [ ] Support word access (mem_size = 10)
- [ ] Implement sign extension for sub-word reads
- [ ] Create tb/tb_data_memory.sv testbench
- [ ] Test word read/write
- [ ] Test byte read/write
- [ ] Test halfword read/write
- [ ] Test write-read coherence
- [ ] Test reset behavior (memory preserved)
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 2.4: Implement Register File Module
**Status:** not_started
**Description:** Implement register_file.sv with 32 GPRs, dual read ports, and x0 hardwiring.

#### Subtasks:
- [ ] Create rtl/register_file.sv with module interface
- [ ] Implement 32-register storage (x1-x31)
- [ ] Implement dual combinational read ports
- [ ] Implement synchronous write port
- [ ] Hardwire x0 to constant 0
- [ ] Discard writes to x0
- [ ] Create tb/tb_register_file.sv testbench
- [ ] Test x0 always reads 0
- [ ] Test writes to x0 are discarded
- [ ] Test write-read consistency
- [ ] Test dual simultaneous reads
- [ ] Test all 32 registers
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 2.5: Implement ALU Module
**Status:** not_started
**Description:** Implement alu.sv supporting all RV32I arithmetic and logical operations.

#### Subtasks:
- [ ] Create rtl/alu.sv with module interface
- [ ] Implement ADD operation (0000)
- [ ] Implement SUB operation (0001)
- [ ] Implement AND operation (0010)
- [ ] Implement OR operation (0011)
- [ ] Implement XOR operation (0100)
- [ ] Implement SLL operation (0101)
- [ ] Implement SRL operation (0110)
- [ ] Implement SRA operation (0111)
- [ ] Implement SLT operation (1000)
- [ ] Implement SLTU operation (1001)
- [ ] Implement zero flag output
- [ ] Create tb/tb_alu.sv testbench
- [ ] Test all 10 operations
- [ ] Test with edge cases (0, -1, max values)
- [ ] Test shift amounts
- [ ] Test signed/unsigned comparisons
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 2.6: Implement Immediate Generator Module
**Status:** not_started
**Description:** Implement immediate_gen.sv extracting and sign-extending immediates from all instruction formats.

#### Subtasks:
- [ ] Create rtl/immediate_gen.sv with module interface
- [ ] Implement I-type immediate extraction
- [ ] Implement S-type immediate extraction
- [ ] Implement B-type immediate extraction
- [ ] Implement U-type immediate extraction
- [ ] Implement J-type immediate extraction
- [ ] Ensure proper sign extension for each type
- [ ] Create tb/tb_immediate_gen.sv testbench
- [ ] Test all 5 immediate formats
- [ ] Test sign extension with positive values
- [ ] Test sign extension with negative values
- [ ] Test bit field alignment
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 2.7: Implement Control Unit Module
**Status:** not_started
**Description:** Implement control_unit.sv decoding opcodes and generating control signals.

#### Subtasks:
- [ ] Create rtl/control_unit.sv with module interface
- [ ] Implement R-type instruction decoding
- [ ] Implement I-type instruction decoding
- [ ] Implement Load instruction decoding
- [ ] Implement Store instruction decoding
- [ ] Implement Branch instruction decoding
- [ ] Implement JAL instruction decoding
- [ ] Implement JALR instruction decoding
- [ ] Implement LUI instruction decoding
- [ ] Implement AUIPC instruction decoding
- [ ] Generate all control signals (reg_write, mem_write, alu_src, etc.)
- [ ] Handle invalid opcodes (deassert all signals)
- [ ] Create tb/tb_control_unit.sv testbench
- [ ] Test each instruction type
- [ ] Test control signal combinations
- [ ] Test invalid opcode handling
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 2.8: Implement Branch Unit Module
**Status:** not_started
**Description:** Implement branch_unit.sv evaluating all branch conditions.

#### Subtasks:
- [ ] Create rtl/branch_unit.sv with module interface
- [ ] Implement BEQ condition (equal)
- [ ] Implement BNE condition (not equal)
- [ ] Implement BLT condition (less than signed)
- [ ] Implement BGE condition (greater or equal signed)
- [ ] Implement BLTU condition (less than unsigned)
- [ ] Implement BGEU condition (greater or equal unsigned)
- [ ] Create tb/tb_branch_unit.sv testbench
- [ ] Test all 6 branch conditions
- [ ] Test with positive operands
- [ ] Test with negative operands
- [ ] Test with zero operands
- [ ] Test boundary values
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 2.9: Integrate RISC-V Core Module
**Status:** not_started
**Description:** Integrate all CPU components into riscv_core.sv single-cycle processor.

#### Subtasks:
- [ ] Create rtl/riscv_core.sv with module interface
- [ ] Instantiate PC module
- [ ] Instantiate register file module
- [ ] Instantiate ALU module
- [ ] Instantiate immediate generator module
- [ ] Instantiate control unit module
- [ ] Instantiate branch unit module
- [ ] Wire instruction fetch datapath
- [ ] Wire decode datapath
- [ ] Wire execute datapath
- [ ] Wire memory interface
- [ ] Wire writeback datapath
- [ ] Implement branch target calculation
- [ ] Create tb/tb_riscv_core.sv testbench
- [ ] Test basic arithmetic instructions
- [ ] Test load/store instructions
- [ ] Test branch instructions
- [ ] Test jump instructions
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

## Phase 3: AI Accelerator

### Task 3.1: Implement MAC Unit Module
**Status:** not_started
**Description:** Implement mac_unit.sv performing multiply-accumulate operations.

#### Subtasks:
- [ ] Create rtl/mac_unit.sv with module interface
- [ ] Implement signed multiplication logic
- [ ] Implement accumulation logic
- [ ] Implement accumulate enable control
- [ ] Support 64-bit result accumulator
- [ ] Implement reset logic
- [ ] Create tb/tb_mac_unit.sv testbench
- [ ] Test multiplication only (accumulate disabled)
- [ ] Test accumulation (accumulate enabled)
- [ ] Test with positive operands
- [ ] Test with negative operands
- [ ] Test overflow into upper 32 bits
- [ ] Test reset behavior
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 3.2: Implement Accelerator Control FSM
**Status:** not_started
**Description:** Implement mac_fsm.sv controlling accelerator operation sequence.

#### Subtasks:
- [ ] Create rtl/mac_fsm.sv with module interface
- [ ] Implement IDLE state logic
- [ ] Implement LOAD state logic
- [ ] Implement COMPUTE state logic
- [ ] Implement DONE state logic
- [ ] Implement state transitions
- [ ] Implement busy flag logic
- [ ] Implement done flag logic
- [ ] Implement memory read request generation
- [ ] Implement address generation for operand fetching
- [ ] Handle element counting
- [ ] Handle zero element count edge case
- [ ] Create tb/tb_mac_fsm.sv testbench
- [ ] Test state transitions
- [ ] Test with normal element count
- [ ] Test with zero element count
- [ ] Test busy and done flags
- [ ] Test reset behavior
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 3.3: Implement Memory-Mapped Accelerator Interface
**Status:** not_started
**Description:** Implement mac_accelerator.sv integrating MAC unit, FSM, and register interface.

#### Subtasks:
- [ ] Create rtl/mac_accelerator.sv with module interface
- [ ] Instantiate MAC unit
- [ ] Instantiate control FSM
- [ ] Implement address decoder for register map
- [ ] Implement COMMAND register (write-only, offset 0x00)
- [ ] Implement ADDR_A register (read/write, offset 0x04)
- [ ] Implement ADDR_B register (read/write, offset 0x08)
- [ ] Implement COUNT register (read/write, offset 0x0C)
- [ ] Implement STATUS register (read-only, offset 0x10)
- [ ] Implement RESULT_L register (read-only, offset 0x14)
- [ ] Implement RESULT_H register (read-only, offset 0x18)
- [ ] Wire register writes to FSM control
- [ ] Wire FSM status to STATUS register
- [ ] Wire MAC result to RESULT registers
- [ ] Create tb/tb_mac_accelerator.sv testbench
- [ ] Test register writes
- [ ] Test register reads
- [ ] Test start command
- [ ] Test status reporting
- [ ] Test result retrieval
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

### Task 3.4: Integrate System Top Module
**Status:** not_started
**Description:** Integrate CPU, memories, and accelerator into system_top.sv.

#### Subtasks:
- [ ] Create rtl/system_top.sv with module interface
- [ ] Instantiate RISC-V core
- [ ] Instantiate instruction memory
- [ ] Instantiate data memory
- [ ] Instantiate MAC accelerator
- [ ] Implement address decoder (data memory vs accelerator)
- [ ] Implement memory arbitration (CPU priority)
- [ ] Wire instruction fetch path
- [ ] Wire data memory path
- [ ] Wire accelerator control path
- [ ] Wire accelerator data memory access
- [ ] Create tb/tb_system_top.sv testbench
- [ ] Test CPU-only memory access
- [ ] Test CPU-accelerator communication
- [ ] Test memory arbitration
- [ ] Test concurrent access scenarios
- [ ] Generate and verify waveforms
- [ ] Compile and verify no errors

---

## Phase 4: Software Tools

### Task 4.1: Create RISC-V Assembler
**Status:** not_started
**Description:** Implement assembler.py converting RISC-V assembly to machine code.

#### Subtasks:
- [ ] Create software/assembler.py Python script
- [ ] Implement instruction parsing
- [ ] Implement R-type instruction encoding
- [ ] Implement I-type instruction encoding
- [ ] Implement S-type instruction encoding
- [ ] Implement B-type instruction encoding
- [ ] Implement U-type instruction encoding
- [ ] Implement J-type instruction encoding
- [ ] Implement label resolution
- [ ] Implement pseudo-instruction expansion (LI, MV, etc.)
- [ ] Implement .data section handling
- [ ] Implement .word directive
- [ ] Implement hex file output
- [ ] Add error reporting with line numbers
- [ ] Test with sample programs

---

### Task 4.2: Create Disassembler
**Status:** not_started
**Description:** Implement disassembler.py converting machine code back to assembly.

#### Subtasks:
- [ ] Create software/disassembler.py Python script
- [ ] Implement instruction decoding
- [ ] Implement R-type instruction disassembly
- [ ] Implement I-type instruction disassembly
- [ ] Implement S-type instruction disassembly
- [ ] Implement B-type instruction disassembly
- [ ] Implement U-type instruction disassembly
- [ ] Implement J-type instruction disassembly
- [ ] Format output with addresses and mnemonics
- [ ] Handle invalid/unknown opcodes
- [ ] Test round-trip (assemble → disassemble)

---

### Task 4.3: Write Test Programs
**Status:** not_started
**Description:** Create assembly test programs for verification.

#### Subtasks:
- [ ] Create software/test_basic.s (arithmetic and logical instructions)
- [ ] Create software/test_branch.s (branch instructions)
- [ ] Create software/test_accelerator.s (MAC accelerator test)
- [ ] Create software/test_dot_product.s (complete dot product demo)
- [ ] Create expected output files for each test
- [ ] Assemble all test programs
- [ ] Verify assembled output

---

## Phase 5: Verification Environment

### Task 5.1: Create Base Testbench Infrastructure
**Status:** not_started
**Description:** Create reusable testbench components and utilities.

#### Subtasks:
- [ ] Create tb/tb_base.sv with common testbench utilities
- [ ] Implement clock generation
- [ ] Implement reset sequence
- [ ] Implement check_equal task
- [ ] Implement pass/fail tracking
- [ ] Create testbench template

---

### Task 5.2: Create Reference Model
**Status:** not_started
**Description:** Implement Python ISA simulator for golden reference.

#### Subtasks:
- [ ] Create software/reference_model.py
- [ ] Implement register file model
- [ ] Implement memory model
- [ ] Implement instruction fetch
- [ ] Implement instruction decode
- [ ] Implement R-type execution
- [ ] Implement I-type execution
- [ ] Implement Load/Store execution
- [ ] Implement Branch execution
- [ ] Implement Jump execution
- [ ] Implement MAC accelerator model
- [ ] Test reference model independently

---

### Task 5.3: Create Scoreboard
**Status:** not_started
**Description:** Create scoreboard for comparing DUT output with reference model.

#### Subtasks:
- [ ] Create tb/scoreboard.sv
- [ ] Implement transaction capture
- [ ] Implement reference model interface
- [ ] Implement comparison logic
- [ ] Implement mismatch reporting
- [ ] Implement statistics tracking

---

### Task 5.4: Create Coverage Collector
**Status:** not_started
**Description:** Implement functional coverage tracking.

#### Subtasks:
- [ ] Create tb/coverage.sv
- [ ] Implement instruction type coverage group
- [ ] Implement FSM state coverage group
- [ ] Implement register access coverage group
- [ ] Implement memory operation coverage group
- [ ] Implement branch outcome coverage group
- [ ] Implement coverage reporting

---

## Phase 6: Directed Tests

### Task 6.1: Create Module-Level Tests
**Status:** not_started
**Description:** Enhance all existing module testbenches with comprehensive directed tests.

#### Subtasks:
- [ ] Enhance tb_pc.sv with edge cases
- [ ] Enhance tb_instruction_memory.sv with edge cases
- [ ] Enhance tb_data_memory.sv with edge cases
- [ ] Enhance tb_register_file.sv with edge cases
- [ ] Enhance tb_alu.sv with edge cases
- [ ] Enhance tb_immediate_gen.sv with edge cases
- [ ] Enhance tb_control_unit.sv with edge cases
- [ ] Enhance tb_branch_unit.sv with edge cases
- [ ] Enhance tb_mac_unit.sv with edge cases
- [ ] Enhance tb_mac_fsm.sv with edge cases
- [ ] Run all module tests
- [ ] Verify 100% pass rate

---

### Task 6.2: Create Integration Tests
**Status:** not_started
**Description:** Create system-level integration tests.

#### Subtasks:
- [ ] Create tb/tb_integration_basic.sv (basic instructions)
- [ ] Create tb/tb_integration_memory.sv (load/store tests)
- [ ] Create tb/tb_integration_branch.sv (branch tests)
- [ ] Create tb/tb_integration_accelerator.sv (accelerator tests)
- [ ] Run all integration tests
- [ ] Verify expected results

---

### Task 6.3: Create Edge Case Tests
**Status:** not_started
**Description:** Test corner cases and error conditions.

#### Subtasks:
- [ ] Test register x0 behavior thoroughly
- [ ] Test memory alignment edge cases
- [ ] Test accelerator with zero count
- [ ] Test accelerator with single element
- [ ] Test reset during operation
- [ ] Test overflow conditions
- [ ] Document all edge cases tested

---

## Phase 7: Randomized Tests

### Task 7.1: Create Random Instruction Generator
**Status:** not_started
**Description:** Implement constrained-random instruction generation.

#### Subtasks:
- [ ] Create software/random_test_gen.py
- [ ] Implement random R-type generation
- [ ] Implement random I-type generation
- [ ] Implement random Load/Store generation
- [ ] Implement random Branch generation
- [ ] Implement random Jump generation
- [ ] Ensure valid instruction encoding
- [ ] Generate test program files

---

### Task 7.2: Create Constrained-Random Tests
**Status:** not_started
**Description:** Run randomized tests with reference model checking.

#### Subtasks:
- [ ] Create tb/tb_random.sv
- [ ] Generate 100 random test programs
- [ ] Run with reference model comparison
- [ ] Track pass/fail statistics
- [ ] Investigate failures
- [ ] Document known limitations

---

### Task 7.3: Add SystemVerilog Assertions
**Status:** not_started
**Description:** Add protocol and invariant assertions to RTL modules.

#### Subtasks:
- [ ] Add PC alignment assertion
- [ ] Add x0 hardwiring assertion
- [ ] Add FSM state transition assertions
- [ ] Add busy/done flag assertions
- [ ] Add memory access protocol assertions
- [ ] Test assertion triggering with injected errors

---

### Task 7.4: Measure and Report Coverage
**Status:** not_started
**Description:** Collect and analyze functional coverage metrics.

#### Subtasks:
- [ ] Run all tests with coverage enabled
- [ ] Collect instruction type coverage
- [ ] Collect FSM state coverage
- [ ] Collect register access coverage
- [ ] Collect memory operation coverage
- [ ] Generate coverage report
- [ ] Verify ≥90% coverage achieved

---

## Phase 8: Documentation

### Task 8.1: Create README
**Status:** not_started
**Description:** Write comprehensive README.md with project overview.

#### Subtasks:
- [ ] Write project description
- [ ] Document features
- [ ] Document architecture overview
- [ ] Document directory structure
- [ ] Document prerequisites
- [ ] Document build instructions
- [ ] Document simulation instructions
- [ ] Add example usage
- [ ] Add troubleshooting section

---

### Task 8.2: Create Architecture Diagrams
**Status:** not_started
**Description:** Create visual architecture documentation.

#### Subtasks:
- [ ] Create system block diagram
- [ ] Create CPU datapath diagram
- [ ] Create accelerator FSM state diagram
- [ ] Create memory map diagram
- [ ] Create timing diagrams
- [ ] Export to PNG/SVG format
- [ ] Add to documentation

---

### Task 8.3: Create Build and Usage Guide
**Status:** not_started
**Description:** Document detailed build and usage procedures.

#### Subtasks:
- [ ] Document toolchain installation
- [ ] Document Makefile targets
- [ ] Document test execution
- [ ] Document waveform viewing
- [ ] Document assembly programming
- [ ] Add code examples
- [ ] Add FAQ section

---

## Phase 9: Interview Preparation

### Task 9.1: Create Technical Interview Questions
**Status:** not_started
**Description:** Generate 50 interview questions with detailed answers.

#### Subtasks:
- [ ] Write 10 questions on RISC-V architecture
- [ ] Write 10 questions on single-cycle processor design
- [ ] Write 10 questions on memory systems
- [ ] Write 10 questions on accelerator design
- [ ] Write 10 questions on verification methodology
- [ ] Write detailed answers for all questions
- [ ] Include design trade-offs and alternatives

---

### Task 9.2: Create Project Presentation Materials
**Status:** not_started
**Description:** Prepare materials for presenting project in interviews.

#### Subtasks:
- [ ] Write 5-minute project overview script
- [ ] Write 10-minute deep-dive script
- [ ] Create talking points for each component
- [ ] Prepare key metrics (lines of code, test coverage, etc.)
- [ ] Practice presentation timing

---

### Task 9.3: Create Portfolio Descriptions
**Status:** not_started
**Description:** Write project descriptions for resume, GitHub, and LinkedIn.

#### Subtasks:
- [ ] Write 3-4 resume bullet points
- [ ] Write GitHub repository description (300 words)
- [ ] Write LinkedIn project description (500 words)
- [ ] Highlight technical skills demonstrated
- [ ] Highlight measurable achievements
- [ ] Include relevant keywords for searchability
