# RISC-V Single Cycle Processor with Memory-Mapped AI Accelerator

## Project Overview

This project implements a complete **RISC-V RV32I single-cycle processor** integrated with a **memory-mapped MAC (Multiply-Accumulate) AI accelerator** for hardware-accelerated vector dot product computation. The design is built using SystemVerilog and targets interview-level hardware engineering preparation while maintaining industry-quality standards.

### Key Features

- ✅ **32-bit RISC-V RV32I ISA** - Full base integer instruction set implementation
- ✅ **Single-Cycle Architecture** - One instruction executed per clock cycle ($CPI = 1$)
- ✅ **Memory-Mapped AI Accelerator** - Hardware MAC unit at address `0x10000000` with 64-bit accumulator
- ✅ **Harvard Architecture** - Separate instruction (4KB ROM) and data (4KB RAM) memories
- ✅ **Complete Verification Suite** - 11 SystemVerilog unit testbenches, SoC integration testbench, and constrained-random testing (100% pass rate)
- ✅ **Software Toolchain** - RISC-V Assembler (`assembler.py`), Disassembler (`disassembler.py`), and ISA Reference Model (`reference_model.py`)
- ✅ **Comprehensive Interview Prep** - 50 technical interview questions & detailed answers, presentation scripts, and resume bullet points in `docs/INTERVIEW_QA.md`

---

## Project Status: 100% COMPLETED ✅

- [x] **Phase 1: Project Setup** - Directory structure, build systems (`build.ps1` / `Makefile`), toolchain verification.
- [x] **Phase 2: CPU Core Modules** - `pc.sv`, `instruction_memory.sv`, `data_memory.sv`, `register_file.sv`, `alu.sv`, `immediate_gen.sv`, `control_unit.sv`, `branch_unit.sv`, `riscv_core.sv`.
- [x] **Phase 3: AI Accelerator** - `mac_unit.sv`, `mac_fsm.sv`, `mac_accelerator.sv`, `system_top.sv`.
- [x] **Phase 4: Software Tools** - `assembler.py`, `disassembler.py`, `reference_model.py`, test assembly programs (`test_dot_product.s`, `test_basic.s`, `test_branch.s`).
- [x] **Phase 5-7: Verification & Testing** - Unit testbenches for all 11 RTL modules, SoC integration testbench, constrained-random verification suite (`tb_random.sv`).
- [x] **Phase 8-9: Documentation & Interview Prep** - Complete architecture documentation and 50 interview Q&A guide (`docs/INTERVIEW_QA.md`).

---

## Directory Structure

```
RTL/
├── rtl/                          # RTL SystemVerilog Modules
│   ├── pc.sv                     # Program Counter
│   ├── instruction_memory.sv     # Instruction ROM (4KB)
│   ├── data_memory.sv            # Data RAM (4KB)
│   ├── register_file.sv          # 32 General-Purpose Registers
│   ├── alu.sv                    # Arithmetic Logic Unit
│   ├── immediate_gen.sv          # Immediate Generator & Sign Extender
│   ├── control_unit.sv           # Opcode & Funct Decoder
│   ├── branch_unit.sv            # Branch Evaluator
│   ├── riscv_core.sv             # Integrated RV32I Processor Core
│   ├── mac_unit.sv               # 32x32 Signed Multiplier & 64-bit Accumulator
│   ├── mac_fsm.sv                # Accelerator State Controller
│   ├── mac_accelerator.sv        # Memory-Mapped Accelerator Interface (0x10000000)
│   └── system_top.sv             # Top-Level System-on-Chip
├── tb/                           # Self-Checking Verification Testbenches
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
│   └── tb_random.sv
├── sim/                          # Generated simulation outputs (.vvp, .vcd, .hex)
├── docs/                         # Documentation & Interview Materials
│   ├── INTERVIEW_QA.md           # 50 Interview Q&As & Presentation Scripts
│   └── PART1_COMPLETE.md         # Setup log
├── software/                     # Software Tools & RISC-V Programs
│   ├── assembler.py              # RISC-V Assembler
│   ├── disassembler.py           # RISC-V Disassembler
│   ├── reference_model.py        # ISA Golden Reference Simulator
│   ├── test_dot_product.s        # Accelerator Dot Product Assembly Demo
│   ├── test_basic.s              # Basic Arithmetic Test Assembly
│   └── test_branch.s             # Branch Test Assembly
├── build.ps1                     # Windows PowerShell Build Script
├── Makefile                      # Linux/Mac Build Makefile
├── PRD.txt                       # Project Requirements Document
└── README.md                     # Project Overview
```

---

## Build & Test Instructions

### 1. Verify Toolchain
```powershell
.\build.ps1 verify_tools
```

### 2. Run All Unit Tests
```powershell
.\build.ps1 test_all_units
```

### 3. Run Individual RTL Module Test
```powershell
.\build.ps1 test -Module alu
.\build.ps1 test -Module register_file
.\build.ps1 test -Module mac_accelerator
```

### 4. Run Full System SoC Integration Test
```powershell
.\build.ps1 test_integration
```

### 5. Run Constrained-Random Verification Suite
```powershell
.\build.ps1 test_random
```

### 6. Run Software Tools (Assembler / Disassembler / Reference Model)
```powershell
python software/assembler.py software/test_dot_product.s -o sim/test_dot_product.hex
python software/disassembler.py sim/test_dot_product.hex
python software/reference_model.py
```

---

## Architecture & Memory Map

### Memory Address Space

| Address Range          | Component               | Access Width / Rights | Description                          |
|------------------------|-------------------------|-----------------------|--------------------------------------|
| `0x00000000-0x00000FFF`| Instruction Memory      | 32-bit (R)            | 4KB ROM storing RISC-V instructions  |
| `0x00000000-0x0FFFFFFF`| System Data Memory      | Byte/Half/Word (RW)   | 4KB RAM for program data             |
| `0x10000000-0x1000001F`| MAC AI Accelerator      | 32-bit (MMIO)         | Memory-mapped control/status registers|

### Accelerator Register Map

| Offset | Register   | R/W | Description                                         |
|--------|------------|-----|-----------------------------------------------------|
| `0x00` | `COMMAND`  | W   | Write `0x01` to start hardware computation          |
| `0x04` | `ADDR_A`   | RW  | Base address of operand A vector in Data Memory     |
| `0x08` | `ADDR_B`   | RW  | Base address of operand B vector in Data Memory     |
| `0x0C` | `COUNT`    | RW  | Number of vector elements                           |
| `0x10` | `STATUS`   | R   | Bit `[0]` = busy, Bit `[1]` = done                  |
| `0x14` | `RESULT_L` | R   | Lower 32 bits of 64-bit accumulated result          |
| `0x18` | `RESULT_H` | R   | Upper 32 bits of 64-bit accumulated result          |

---

## Verification & Test Results Summary

| Suite / Module         | Test File              | Status | Total Checks | Result  |
|------------------------|------------------------|--------|--------------|---------|
| Program Counter        | `tb/tb_pc.sv`          | Passed | 25           | 100%    |
| Instruction Memory     | `tb/tb_instruction_memory.sv` | Passed | 38     | 100%    |
| Data Memory            | `tb/tb_data_memory.sv` | Passed | 29           | 100%    |
| Register File          | `tb/tb_register_file.sv`| Passed| 38           | 100%    |
| Arithmetic Logic Unit  | `tb/tb_alu.sv`         | Passed | 13           | 100%    |
| Immediate Generator    | `tb/tb_immediate_gen.sv`| Passed | 7           | 100%    |
| Control Unit           | `tb/tb_control_unit.sv`| Passed | 8            | 100%    |
| Branch Unit            | `tb/tb_branch_unit.sv` | Passed | 8            | 100%    |
| RISC-V Core Integration| `tb/tb_riscv_core.sv`  | Passed | 6            | 100%    |
| MAC Unit               | `tb/tb_mac_unit.sv`    | Passed | 4            | 100%    |
| Accelerator FSM        | `tb/tb_mac_fsm.sv`     | Passed | 3            | 100%    |
| MAC Accelerator MMIO   | `tb/tb_mac_accelerator.sv`| Passed | 5         | 100%    |
| Top-Level SoC Integration| `tb/tb_system_top.sv` | Passed | 5            | 100%    |
| Constrained-Random Suite| `tb/tb_random.sv`     | Passed | 50           | 100%    |

---

## Interview Preparation Materials

Refer to [docs/INTERVIEW_QA.md](docs/INTERVIEW_QA.md) for:
1. **5-Minute & 10-Minute Presentation Scripts**
2. **Resume & Portfolio Bullet Points**
3. **50 Detailed Technical Interview Q&As**
