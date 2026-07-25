#!/usr/bin/env python3
"""
============================================================================
RISC-V RV32I Disassembler
============================================================================
Description:
    Decodes 32-bit machine code hex values back into readable RISC-V assembly.
============================================================================
"""

import sys

ABI_NAMES = [
    'zero', 'ra', 'sp', 'gp', 'tp', 't0', 't1', 't2',
    's0', 's1', 'a0', 'a1', 'a2', 'a3', 'a4', 'a5',
    'a6', 'a7', 's2', 's3', 's4', 's5', 's6', 's7',
    's8', 's9', 's10', 's11', 't3', 't4', 't5', 't6'
]

def reg(r):
    return ABI_NAMES[r]

def sign_extend(val, bits):
    sign_bit = 1 << (bits - 1)
    return (val & (sign_bit - 1)) - (val & sign_bit)

def disassemble_word(word, pc=0):
    opcode = word & 0x7F
    rd = (word >> 7) & 0x1F
    funct3 = (word >> 12) & 0x7
    rs1 = (word >> 15) & 0x1F
    rs2 = (word >> 20) & 0x1F
    funct7 = (word >> 25) & 0x7F

    # R-type
    if opcode == 0x33:
        names = {0: 'add' if funct7==0 else 'sub', 1: 'sll', 2: 'slt', 3: 'sltu', 4: 'xor', 5: 'sra' if funct7==0x20 else 'srl', 6: 'or', 7: 'and'}
        return f"{names[funct3]} {reg(rd)}, {reg(rs1)}, {reg(rs2)}"

    # I-type ALU
    elif opcode == 0x13:
        imm = sign_extend((word >> 20) & 0xFFF, 12)
        names = {0: 'addi', 1: 'slli', 2: 'slti', 3: 'sltiu', 4: 'xori', 5: 'srai' if (funct7 & 0x20) else 'srli', 6: 'ori', 7: 'andi'}
        return f"{names[funct3]} {reg(rd)}, {reg(rs1)}, {imm}"

    # Loads
    elif opcode == 0x03:
        imm = sign_extend((word >> 20) & 0xFFF, 12)
        names = {0: 'lb', 1: 'lh', 2: 'lw', 4: 'lbu', 5: 'lhu'}
        return f"{names[funct3]} {reg(rd)}, {imm}({reg(rs1)})"

    # Stores
    elif opcode == 0x23:
        imm11_5 = (word >> 25) & 0x7F
        imm4_0 = (word >> 7) & 0x1F
        imm = sign_extend((imm11_5 << 5) | imm4_0, 12)
        names = {0: 'sb', 1: 'sh', 2: 'sw'}
        return f"{names[funct3]} {reg(rs2)}, {imm}({reg(rs1)})"

    # Branches
    elif opcode == 0x63:
        b12 = (word >> 31) & 1
        b10_5 = (word >> 25) & 0x3F
        b4_1 = (word >> 8) & 0xF
        b11 = (word >> 7) & 1
        raw_imm = (b12 << 12) | (b11 << 11) | (b10_5 << 5) | (b4_1 << 1)
        imm = sign_extend(raw_imm, 13)
        names = {0: 'beq', 1: 'bne', 4: 'blt', 5: 'bge', 6: 'bltu', 7: 'bgeu'}
        target = pc + imm
        return f"{names[funct3]} {reg(rs1)}, {reg(rs2)}, {target} (offset {imm})"

    # LUI / AUIPC
    elif opcode == 0x37:
        imm = (word >> 12) & 0xFFFFF
        return f"lui {reg(rd)}, 0x{imm:x}"
    elif opcode == 0x17:
        imm = (word >> 12) & 0xFFFFF
        return f"auipc {reg(rd)}, 0x{imm:x}"

    # JAL / JALR
    elif opcode == 0x6F:
        j20 = (word >> 31) & 1
        j10_1 = (word >> 21) & 0x3FF
        j11 = (word >> 20) & 1
        j19_12 = (word >> 12) & 0xFF
        raw_imm = (j20 << 20) | (j19_12 << 12) | (j11 << 11) | (j10_1 << 1)
        imm = sign_extend(raw_imm, 21)
        target = pc + imm
        return f"jal {reg(rd)}, {target} (offset {imm})"
    elif opcode == 0x67:
        imm = sign_extend((word >> 20) & 0xFFF, 12)
        return f"jalr {reg(rd)}, {reg(rs1)}, {imm}"

    return f"unknown (0x{word:08x})"

def main():
    if len(sys.argv) < 2:
        print("Usage: python disassembler.py <hex_file>")
        sys.exit(1)

    filename = sys.argv[1]
    pc = 0
    with open(filename, 'r') as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            word = int(line, 16)
            asm = disassemble_word(word, pc)
            print(f"0x{pc:04x}: {word:08x}   {asm}")
            pc += 4

if __name__ == '__main__':
    main()
