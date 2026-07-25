#!/usr/bin/env python3
"""
============================================================================
RISC-V ISA & MAC Accelerator Golden Reference Model
============================================================================
Description:
    Software simulator modeling RV32I CPU and Memory-Mapped MAC Accelerator
    behavior to compute expected golden state for scoreboarding.
============================================================================
"""

import sys

class RiscvReferenceModel:
    def __init__(self, imem_words=1024, dmem_words=1024):
        self.regs = [0] * 32
        self.pc = 0
        self.imem = [0x00000013] * imem_words # NOPs
        self.dmem = [0] * dmem_words

        # MAC Accelerator State
        self.acc_addr_a = 0
        self.acc_addr_b = 0
        self.acc_count = 0
        self.acc_busy = 0
        self.acc_done = 0
        self.acc_result = 0

    def load_program(self, hex_lines):
        for i, line in enumerate(hex_lines):
            line = line.strip()
            if line:
                self.imem[i] = int(line, 16)

    def write_dmem(self, byte_addr, val, size=2):
        word_idx = byte_addr >> 2
        offset = byte_addr & 3
        if word_idx >= len(self.dmem):
            return

        if size == 2: # Word
            self.dmem[word_idx] = val & 0xFFFFFFFF
        elif size == 1: # Halfword
            curr = self.dmem[word_idx]
            if (offset & 2) == 0:
                self.dmem[word_idx] = (curr & 0xFFFF0000) | (val & 0xFFFF)
            else:
                self.dmem[word_idx] = (curr & 0x0000FFFF) | ((val & 0xFFFF) << 16)
        elif size == 0: # Byte
            curr = self.dmem[word_idx]
            shift = offset * 8
            mask = ~(0xFF << shift) & 0xFFFFFFFF
            self.dmem[word_idx] = (curr & mask) | ((val & 0xFF) << shift)

    def read_dmem(self, byte_addr, size=2):
        # Memory mapped accelerator check
        if byte_addr >= 0x10000000:
            reg_offset = byte_addr & 0x1F
            if reg_offset == 0x04: return self.acc_addr_a
            elif reg_offset == 0x08: return self.acc_addr_b
            elif reg_offset == 0x0C: return self.acc_count
            elif reg_offset == 0x10: return (self.acc_done << 1) | self.acc_busy
            elif reg_offset == 0x14: return self.acc_result & 0xFFFFFFFF
            elif reg_offset == 0x18: return (self.acc_result >> 32) & 0xFFFFFFFF
            return 0

        word_idx = byte_addr >> 2
        offset = byte_addr & 3
        if word_idx >= len(self.dmem):
            return 0

        word_data = self.dmem[word_idx]
        if size == 2: return word_data
        elif size == 1:
            val = (word_data >> 16) if (offset & 2) else (word_data & 0xFFFF)
            return (val - 0x10000) if (val & 0x8000) else val
        elif size == 0:
            val = (word_data >> (offset * 8)) & 0xFF
            return (val - 0x100) if (val & 0x80) else val
        return 0

    def write_dmem_bus(self, byte_addr, val):
        if byte_addr >= 0x10000000:
            reg_offset = byte_addr & 0x1F
            if reg_offset == 0x00 and (val & 1):
                self.run_accelerator()
            elif reg_offset == 0x04: self.acc_addr_a = val
            elif reg_offset == 0x08: self.acc_addr_b = val
            elif reg_offset == 0x0C: self.acc_count = val
        else:
            self.write_dmem(byte_addr, val, size=2)

    def run_accelerator(self):
        self.acc_busy = 1
        acc = 0
        for i in range(self.acc_count):
            a_val = self.read_dmem(self.acc_addr_a + (i * 4), size=2)
            b_val = self.read_dmem(self.acc_addr_b + (i * 4), size=2)
            # Sign extend 32-bit
            if a_val & 0x80000000: a_val -= 0x100000000
            if b_val & 0x80000000: b_val -= 0x100000000
            acc += (a_val * b_val)
        self.acc_result = acc
        self.acc_busy = 0
        self.acc_done = 1

    def step(self):
        if (self.pc >> 2) >= len(self.imem):
            return False

        word = self.imem[self.pc >> 2]
        opcode = word & 0x7F
        rd = (word >> 7) & 0x1F
        funct3 = (word >> 12) & 0x7
        rs1 = (word >> 15) & 0x1F
        rs2 = (word >> 20) & 0x1F
        funct7 = (word >> 25) & 0x7F

        next_pc = self.pc + 4

        # ALU ops...
        if opcode == 0x33: # R-type
            v1 = self.regs[rs1]
            v2 = self.regs[rs2]
            res = 0
            if funct3 == 0: res = (v1 - v2) if funct7 == 0x20 else (v1 + v2)
            elif funct3 == 1: res = v1 << (v2 & 0x1F)
            elif funct3 == 2: res = 1 if ((v1 - 0x100000000 if v1 & 0x80000000 else v1) < (v2 - 0x100000000 if v2 & 0x80000000 else v2)) else 0
            elif funct3 == 3: res = 1 if (v1 & 0xFFFFFFFF) < (v2 & 0xFFFFFFFF) else 0
            elif funct3 == 4: res = v1 ^ v2
            elif funct3 == 5: res = ((v1 - 0x100000000 if v1 & 0x80000000 else v1) >> (v2 & 0x1F)) if funct7 == 0x20 else (v1 >> (v2 & 0x1F))
            elif funct3 == 6: res = v1 | v2
            elif funct3 == 7: res = v1 & v2
            if rd != 0: self.regs[rd] = res & 0xFFFFFFFF

        elif opcode == 0x13: # I-type ALU
            v1 = self.regs[rs1]
            raw_imm = (word >> 20) & 0xFFF
            imm = (raw_imm - 0x1000) if (raw_imm & 0x800) else raw_imm
            res = 0
            if funct3 == 0: res = v1 + imm
            elif funct3 == 4: res = v1 ^ imm
            elif funct3 == 6: res = v1 | imm
            elif funct3 == 7: res = v1 & imm
            if rd != 0: self.regs[rd] = res & 0xFFFFFFFF

        elif opcode == 0x03: # Load
            raw_imm = (word >> 20) & 0xFFF
            imm = (raw_imm - 0x1000) if (raw_imm & 0x800) else raw_imm
            addr = self.regs[rs1] + imm
            val = self.read_dmem(addr, size=funct3 & 3)
            if rd != 0: self.regs[rd] = val & 0xFFFFFFFF

        elif opcode == 0x23: # Store
            imm11_5 = (word >> 25) & 0x7F
            imm4_0 = (word >> 7) & 0x1F
            raw_imm = (imm11_5 << 5) | imm4_0
            imm = (raw_imm - 0x1000) if (raw_imm & 0x800) else raw_imm
            addr = self.regs[rs1] + imm
            self.write_dmem_bus(addr, self.regs[rs2])

        elif opcode == 0x63: # Branch
            v1 = self.regs[rs1]
            v2 = self.regs[rs2]
            b12 = (word >> 31) & 1
            b10_5 = (word >> 25) & 0x3F
            b4_1 = (word >> 8) & 0xF
            b11 = (word >> 7) & 1
            raw_imm = (b12 << 12) | (b11 << 11) | (b10_5 << 5) | (b4_1 << 1)
            imm = (raw_imm - 0x2000) if (raw_imm & 0x1000) else raw_imm
            taken = False
            if funct3 == 0: taken = (v1 == v2)
            elif funct3 == 1: taken = (v1 != v2)
            if taken: next_pc = self.pc + imm

        elif opcode == 0x37: # LUI
            imm = (word >> 12) & 0xFFFFF
            if rd != 0: self.regs[rd] = (imm << 12) & 0xFFFFFFFF

        self.pc = next_pc
        self.regs[0] = 0
        return True

def main():
    sim = RiscvReferenceModel()
    sim.dmem[0x100 >> 2] = 3
    sim.dmem[0x104 >> 2] = 4
    sim.dmem[0x200 >> 2] = 5
    sim.dmem[0x204 >> 2] = 6

    # Run reference MAC accelerator calculation directly
    sim.acc_addr_a = 0x100
    sim.acc_addr_b = 0x200
    sim.acc_count = 2
    sim.run_accelerator()

    print("Reference Model Dot Product Result:", sim.acc_result)
    assert sim.acc_result == 39, "Reference calculation failed!"
    print("Reference model simulation verified successfully!")

if __name__ == '__main__':
    main()
