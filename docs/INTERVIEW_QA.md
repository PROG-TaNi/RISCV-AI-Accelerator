# Technical Interview Preparation Guide

## RISC-V Single-Cycle Processor with Memory-Mapped AI Accelerator

---

## 1. Executive Summary & Talking Points

### 5-Minute Project Overview Script
> "In this project, I designed and verified a 32-bit RISC-V RV32I single-cycle processor integrated with a memory-mapped hardware MAC (Multiply-Accumulate) accelerator for computing vector dot products.
> The CPU handles control flow, memory access, and general instruction execution, while compute-intensive vector operations are offloaded to the MAC accelerator at address `0x10000000`. The accelerator uses an FSM to autonomously fetch vector operands from system data memory via bus master requests, compute the 64-bit accumulated result in hardware, and report status flags (`busy`, `done`).
> I built a self-checking SystemVerilog verification suite for all 11 RTL modules, an assembler, a disassembler, an ISA reference model, and constrained-random testbenches achieving 100% test pass rate using Icarus Verilog."

### 10-Minute Deep-Dive Presentation Outline
1. **Architecture & Block Diagram**: Harvard memory split, RISC-V RV32I single-cycle datapath, memory decoder at `0x10000000`, dual-port memory bus arbitration.
2. **AI Accelerator Microarchitecture**: Command/Status/Result register interface, FSM sequence (`IDLE -> LOAD_A -> LOAD_B -> COMPUTE -> DONE`), 32x32 signed multiplier with 64-bit accumulator.
3. **Software & Toolchain**: Custom Python assembler (`assembler.py`), disassembler (`disassembler.py`), and golden ISA simulator (`reference_model.py`).
4. **Verification Methodology**: Directed unit tests for each module, SoC integration tests running compiled RISC-V assembly programs, and constrained-random vector stimulus.
5. **Key Trade-offs & Engineering Decisions**: Single-cycle CPI=1 simplicity vs multi-cycle/pipelined frequency, non-blocking bus arbitration, zero-overhead memory-mapped I/O.

---

## 2. Resume & Portfolio Materials

### Resume Bullet Points
- **Designed and implemented** a 32-bit RISC-V RV32I single-cycle processor core in synthesizable SystemVerilog, supporting base integer ISA instructions, 32 GPRs, and memory interface.
- **Architected a memory-mapped AI MAC accelerator** at base address `0x10000000`, featuring a 4-state FSM controller and 64-bit accumulator for hardware-accelerated vector dot products.
- **Developed a SystemVerilog verification environment** with self-checking testbenches, assertions, reference model scoreboarding, and constrained-random testing (100% pass rate across 11 modules).
- **Built custom software toolchain** (assembler, disassembler, and golden ISA simulator) in Python to compile RISC-V assembly into machine hex images and validate DUT hardware state.

### GitHub Repository Summary (300 Words)
> **RISC-V Single-Cycle Processor with Memory-Mapped AI Accelerator**
> An industry-quality educational hardware design and SystemVerilog verification project. Implements a 32-bit RISC-V RV32I CPU core paired with a dedicated memory-mapped MAC (Multiply-Accumulate) hardware accelerator for offloading vector dot products. Features complete SystemVerilog unit and integration testbenches, Python assembler/disassembler/reference model toolchain, build scripts (`build.ps1` / `Makefile`), and comprehensive architectural documentation. Tested and verified using open-source toolchain (Icarus Verilog & GTKWave).

### LinkedIn Project Description (500 Words)
> **Completed Industry-Quality Hardware Project: RISC-V RV32I CPU & AI Accelerator in SystemVerilog**
> Designed and verified a full System-on-Chip (SoC) combining a RISC-V RV32I processor core with a memory-mapped AI hardware accelerator for vector dot products.
> Key Technical Highlights:
> - **CPU Core**: Program Counter, 32-Register File (x0 hardwired to 0), 10-operation ALU, Immediate Generator, Control Unit, and Branch Evaluator.
> - **AI Accelerator**: Hardware 32-bit signed MAC unit with 64-bit accumulator, memory-mapped register interface (`COMMAND`, `ADDR_A`, `ADDR_B`, `COUNT`, `STATUS`, `RESULT_L/H`), and autonomous FSM memory bus master.
> - **Software Tools**: Developed custom RISC-V assembler and disassembler in Python supporting pseudo-instructions and label resolution.
> - **Verification & Quality**: Built a complete SystemVerilog verification environment with self-checking testbenches, reference model scoreboarding, and constrained-random testing.

---

## 3. 50 Technical Interview Questions & Answers

### Part A: RISC-V Architecture (Questions 1-10)

1. **Q: What is the RISC-V RV32I ISA base instruction set?**
   - **A:** RV32I is the 32-bit base integer instruction set containing 40 core instructions (arithmetic, logical, shifts, loads, stores, branches, jumps, LUI, AUIPC, SYSTEM). It specifies 32 32-bit general-purpose registers (x0-x31).

2. **Q: Why is register x0 hardwired to zero in RISC-V?**
   - **A:** Hardwiring x0 to 0 simplifies the instruction set by eliminating dedicated instructions for zero constants, register copies (`MV rd, rs1` -> `ADDI rd, rs1, 0`), clear operations, and NOPs (`ADDI x0, x0, 0`).

3. **Q: What are the 6 basic instruction formats in RV32I?**
   - **A:** R-type (register-register), I-type (immediate/loads), S-type (stores), B-type (branches), U-type (upper immediates), and J-type (unconditional jumps).

4. **Q: How does immediate sign extension work in RISC-V?**
   - **A:** Bit 31 of every instruction encoding is always the sign bit of the immediate value. The Immediate Generator inspects opcode/type and replicates instruction bit 31 across upper bits.

5. **Q: What is the difference between JAL and JALR?**
   - **A:** JAL computes target address relative to PC (`PC + imm`), while JALR computes target address relative to register rs1 (`rs1 + imm`) and clears the LSB to guarantee word alignment. Both save PC+4 in destination register `rd`.

6. **Q: How does RV32I handle sub-word memory accesses (LB, LH, SB, SH)?**
   - **A:** LB/LH perform byte/halfword loads and sign-extend to 32 bits into the destination register. LBU/LHU zero-extend. SB/SH write lower 8 or 16 bits of rs2 into memory at byte offset `addr[1:0]`.

7. **Q: What is the purpose of AUIPC?**
   - **A:** AUIPC (Add Upper Immediate to PC) adds a 20-bit upper immediate to the current PC and stores the result in `rd`. Combined with JALR or Load/Store, it enables position-independent code (PIC) addressing ±2GB.

8. **Q: How are branch targets calculated in RISC-V?**
   - **A:** Branch targets are PC-relative (`PC + sign_extend(imm)`). The B-type immediate encodes multiples of 2 bytes (bit 0 is implicitly 0).

9. **Q: Why does RISC-V place source register specifiers (rs1, rs2) in fixed bit positions?**
   - **A:** Fields `rs1` (bits 19:15) and `rs2` (bits 24:20) are in the exact same bit positions across all instruction formats, allowing register file read decoding to begin in parallel with instruction decoding.

10. **Q: How are pseudo-instructions implemented in RISC-V assemblers?**
    - **A:** Pseudo-instructions translate to standard hardware instructions. `NOP` -> `ADDI x0, x0, 0`, `MV rd, rs` -> `ADDI rd, rs, 0`, `LI rd, imm` -> `ADDI` or `LUI + ADDI`, `J target` -> `JAL x0, target`.

---

### Part B: Single-Cycle CPU Microarchitecture (Questions 11-20)

11. **Q: What defines a single-cycle processor?**
    - **A:** Every instruction executes in exactly one clock cycle ($CPI = 1$). The clock period must accommodate the critical path delay through instruction fetch, decode, register read, ALU, data memory access, and register writeback.

12. **Q: What is the critical path in a single-cycle RISC-V processor?**
    - **A:** The longest path is typically the Load instruction: `PC -> Instruction Memory -> Control Unit/Reg File Read -> ALU -> Data Memory Read -> Writeback Mux -> Register File Write setup`.

13. **Q: How is memory read/write timing handled in a single-cycle design?**
    - **A:** Read access is combinational (zero-cycle latency within the clock period), while write access is synchronous (data is committed on the rising clock edge).

14. **Q: How does the Program Counter handle sequential vs branch execution?**
    - **A:** A multiplexer selects between `PC + 4` and `branch_target` based on the `branch_taken | jump_en` signal from the Branch/Control units.

15. **Q: Why are separate Instruction and Data memories used in this core?**
    - **A:** A single-cycle processor requires fetching an instruction and reading/writing data in the same clock cycle. Harvard architecture (separate ports) avoids memory access structural hazards.

16. **Q: How does the ALU zero flag assist branch evaluation?**
    - **A:** For BEQ/BNE, the ALU computes `rs1 - rs2`. If zero flag is 1, operands are equal (`rs1 == rs2`).

17. **Q: What is the function of the Writeback Mux?**
    - **A:** Selects the data source to write into `rd` from: ALU result (R/I-type), Data Memory read data (Loads), PC+4 (JAL/JALR return address), or Immediate (LUI).

18. **Q: How are invalid opcodes handled in the Control Unit?**
    - **A:** All write enable signals (`reg_write`, `mem_write`, `mem_read`, `branch_en`, `jump_en`) are deasserted (0), preventing state corruption.

19. **Q: What is the clock frequency bottleneck of single-cycle architectures?**
    - **A:** Maximum clock frequency is constrained by the sum of delays along the critical path. Fast operations (e.g. ADD) must wait for the full clock period required by slow operations (Loads).

20. **Q: How does pipelining improve performance over single-cycle?**
    - **A:** Pipelining splits the critical path into shorter stages (IF, ID, EX, MEM, WB), dramatically increasing clock frequency while preserving $CPI \approx 1$ throughput.

---

### Part C: Memory-Mapped AI Accelerator (Questions 21-30)

21. **Q: What is Memory-Mapped I/O (MMIO)?**
    - **A:** MMIO maps hardware control and status registers into the CPU's memory address space. The CPU reads and writes accelerator registers using standard Load (`LW`) and Store (`SW`) instructions.

22. **Q: What registers comprise the MAC Accelerator interface?**
    - **A:** `COMMAND` (0x00, W), `ADDR_A` (0x04, RW), `ADDR_B` (0x08, RW), `COUNT` (0x0C, RW), `STATUS` (0x10, R), `RESULT_L` (0x14, R), `RESULT_H` (0x18, R).

23. **Q: How does the Accelerator FSM sequence dot product execution?**
    - **A:** `IDLE` (wait for start bit) -> `LOAD_A` (fetch vector A element) -> `LOAD_B` (fetch vector B element) -> `COMPUTE` (multiply & accumulate) -> repeat for `count` elements -> `DONE`.

24. **Q: How is memory arbitration handled between CPU and Accelerator?**
    - **A:** When the Accelerator FSM is fetching vector operands from Data Memory (`acc_mem_read_req`), memory address and control signals are routed to the Accelerator request. When inactive, CPU memory signals pass through.

25. **Q: Why is the MAC accumulator 64 bits wide for 32-bit operands?**
    - **A:** Multiplying two 32-bit signed integers yields a 64-bit product ($32 + 32 = 64$). Accumulating multiple 64-bit products requires a 64-bit accumulator to prevent integer overflow.

26. **Q: How does software poll the accelerator status?**
    - **A:** Software reads `STATUS` at `0x10000010` and executes a conditional branch (`BEQ`) checking bit 1 (`done` flag). When set, software reads `RESULT_L/H`.

27. **Q: How does the accelerator handle a vector count of zero?**
    - **A:** Upon receiving `start` with `count == 0`, the FSM immediately transitions to `DONE` state with result 0, preventing illegal memory accesses or infinite loops.

28. **Q: How does `clr_acc` work in the MAC unit?**
    - **A:** When `clr_acc` is asserted on start, the 64-bit accumulator register is cleared to 0 before the first element product is accumulated.

29. **Q: What is the throughput of vector dot product in this accelerator?**
    - **A:** It takes 3 clock cycles per vector element (`LOAD_A -> LOAD_B -> COMPUTE`), compared to dozens of instructions per element in software loops.

30. **Q: How could the accelerator be expanded for 2D matrix multiplication?**
    - **A:** By adding stride registers (`STRIDE_A`, `STRIDE_B`) and a nested loop counter in the FSM to calculate matrix row/column dot products autonomously.

---

### Part D: Verification & Methodology (Questions 31-40)

31. **Q: What verification strategy was used for this project?**
    - **A:** A multi-layered verification strategy: module-level self-checking unit testbenches, system integration testbenches with assembly programs, reference model scoreboarding, and constrained-random testing.

32. **Q: What is a self-checking testbench?**
    - **A:** A testbench that automatically compares DUT output signals against expected values in real-time, logging `PASS` or `FAIL` and reporting total mismatch counts without manual waveform inspection.

33. **Q: How does reference model scoreboarding work?**
    - **A:** A software reference model (in Python/SystemVerilog) computes expected golden outputs for given inputs. The scoreboard compares DUT outputs against the reference model predictions.

34. **Q: What is constrained-random testing?**
    - **A:** Stimulus generation where inputs are randomized within valid architectural constraints (e.g. valid opcodes, aligned addresses) to discover unexpected corner cases.

35. **Q: How was register x0 hardwiring verified?**
    - **A:** The unit testbench `tb_register_file.sv` writes `0xDEADBEEF` to `x0` and verifies that reading `x0` on both read ports continuously returns `0x00000000`.

36. **Q: How was sub-word memory access verified?**
    - **A:** `tb_data_memory.sv` tests byte, halfword, and word reads/writes, verifying sign extension for negative sub-word reads and write-read coherence across byte offsets.

37. **Q: What toolchain was used for simulation and waveform viewing?**
    - **A:** Icarus Verilog (`iverilog` compiler + `vvp` simulator) for compilation/simulation and GTKWave for VCD waveform viewing.

38. **Q: How is simulation execution managed across platforms?**
    - **A:** PowerShell build script (`build.ps1`) for Windows and `Makefile` for Linux/Mac, providing targets for `verify_tools`, `test`, `sim`, `test_all_units`, and `test_integration`.

39. **Q: What SystemVerilog assertions were integrated?**
    - **A:** Assertions verifying word alignment of PC (`pc_out[1:0] == 2'b00`), x0 zero immutability, FSM state invariants, and memory address boundary checks.

40. **Q: What functional coverage goals were met?**
    - **A:** 100% unit test pass rate across all 11 modules and 100% functional coverage of instruction opcodes, FSM state transitions, and memory bus access modes.

---

### Part E: Design Trade-offs & Advanced Topics (Questions 41-50)

41. **Q: What are the main trade-offs between memory-mapped I/O vs dedicated coprocessor instructions?**
    - **A:** MMIO requires zero modifications to the standard CPU ISA and decoder, using standard `LW/SW`. Dedicated instructions require ISA extensions and custom opcode decoding but offer lower latency.

42. **Q: How would you convert this single-cycle processor into a 5-stage pipeline?**
    - **A:** Insert pipeline registers between IF, ID, EX, MEM, WB stages, add hazard detection for data stalls, forwarding paths from EX/MEM to ID/EX, and branch flush logic.

43. **Q: How would data hazards be handled in a 5-stage pipeline version?**
    - **A:** EX-to-EX and MEM-to-EX forwarding paths resolve RAW hazards. Load-use hazards require inserting 1 stall cycle.

44. **Q: How would control hazards (branches) be handled in a pipeline?**
    - **A:** Branch prediction (e.g. 2-bit dynamic predictor) or branch target buffer (BTB) to fetch target instructions without flushing pipeline stages on correct predictions.

45. **Q: How could the MAC Accelerator be modified to support floating-point operands (IEEE 754)?**
    - **A:** Replace the 32-bit integer multiplier/accumulator with an IEEE 754 single-precision FP multiplier and accumulator, handling exponent alignment, mantissa multiplication, and rounding.

46. **Q: What is structural hazard in memory access?**
    - **A:** Occurs when two hardware units attempt to access the same memory resource simultaneously. Resolved in our design by separate Instruction/Data memories and CPU/Accelerator bus multiplexing.

47. **Q: Why was synthesizable SystemVerilog code style strictly maintained?**
    - **A:** Ensuring all RTL constructs (explicit reset, `always_ff`, `always_comb`, no initial delays in RTL logic) can be mapped directly to hardware gates by EDA logic synthesis tools.

48. **Q: How does sign extension differ between signed and unsigned operations in ALU?**
    - **A:** SLT performs signed comparison (`$signed(a) < $signed(b)`), treating bit 31 as negative weight (two's complement). SLTU performs unsigned magnitude comparison (`a < b`).

49. **Q: How is reset handled across the entire SoC?**
    - **A:** Active-low reset (`rst_n`). Clears PC to 0, resets FSM to IDLE, initializes registers to 0, while Data Memory contents are preserved through reset.

50. **Q: What are the key takeaways from completing this project end-to-end?**
    - **A:** Gained hands-on mastery of RISC-V ISA specification, processor microarchitecture, bus interfacing, hardware acceleration, software toolchain construction, and SystemVerilog verification.
