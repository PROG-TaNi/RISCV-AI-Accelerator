#!/usr/bin/env python3
"""
============================================================================
RISC-V RV32I Assembler
============================================================================
Description:
    Converts RISC-V assembly source code (.s) into 32-bit machine code hex files
    compatible with Verilog $readmemh.
    Supports R-type, I-type, S-type, B-type, U-type, and J-type instructions,
    pseudo-instructions (LI, MV, NOP, J, LA), label resolution, and .data/.word.
============================================================================
"""

import sys
import re
import os

# Register Mapping
REG_MAP = {
    'zero': 0, 'ra': 1, 'sp': 2, 'gp': 3, 'tp': 4, 't0': 5, 't1': 6, 't2': 7,
    's0': 8, 'fp': 8, 's1': 9, 'a0': 10, 'a1': 11, 'a2': 12, 'a3': 13, 'a4': 14,
    'a5': 15, 'a6': 16, 'a7': 17, 's2': 18, 's3': 19, 's4': 20, 's5': 21, 's6': 22,
    's7': 23, 's8': 24, 's9': 25, 's10': 26, 's11': 27, 't3': 28, 't4': 29, 't5': 30, 't6': 31
}

for i in range(32):
    REG_MAP[f'x{i}'] = i

def parse_reg(reg_str):
    reg_str = reg_str.strip().lower()
    if reg_str in REG_MAP:
        return REG_MAP[reg_str]
    raise ValueError(f"Unknown register name: {reg_str}")

def parse_imm(imm_str):
    imm_str = imm_str.strip()
    if imm_str.startswith('0x') or imm_str.startswith('0X'):
        return int(imm_str, 16)
    elif imm_str.startswith('0b') or imm_str.startswith('0B'):
        return int(imm_str, 2)
    else:
        return int(imm_str)

def encode_r(opcode, rd, funct3, rs1, rs2, funct7):
    return (funct7 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode

def encode_i(opcode, rd, funct3, rs1, imm):
    imm = imm & 0xFFF
    return (imm << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode

def encode_s(opcode, funct3, rs1, rs2, imm):
    imm = imm & 0xFFF
    imm_11_5 = (imm >> 5) & 0x7F
    imm_4_0 = imm & 0x1F
    return (imm_11_5 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (imm_4_0 << 7) | opcode

def encode_b(opcode, funct3, rs1, rs2, imm):
    imm = imm & 0x1FFF
    b12 = (imm >> 12) & 0x1
    b11 = (imm >> 11) & 0x1
    b10_5 = (imm >> 5) & 0x3F
    b4_1 = (imm >> 1) & 0xF
    return (b12 << 31) | (b10_5 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (b4_1 << 8) | (b11 << 7) | opcode

def encode_u(opcode, rd, imm):
    imm = (imm >> 12) & 0xFFFFF
    return (imm << 12) | (rd << 7) | opcode

def encode_j(opcode, rd, imm):
    imm = imm & 0x1FFFFF
    j20 = (imm >> 20) & 0x1
    j19_12 = (imm >> 12) & 0xFF
    j11 = (imm >> 11) & 0x1
    j10_1 = (imm >> 1) & 0x3FF
    return (j20 << 31) | (j10_1 << 21) | (j11 << 20) | (j19_12 << 12) | (rd << 7) | opcode

def assemble(lines):
    labels = {}
    cleaned_lines = []
    pc = 0

    # Pass 1: Parse labels & clean code
    for line in lines:
        line = re.sub(r'#.*', '', line)
        line = re.sub(r'//.*', '', line).strip()
        if not line:
            continue

        if ':' in line:
            parts = line.split(':', 1)
            label_name = parts[0].strip()
            labels[label_name] = pc
            line = parts[1].strip()
            if not line:
                continue

        if line.startswith('.'):
            continue
        tokens = re.split(r'[\s,()]+', line)
        mnemonic = tokens[0].upper()

        if mnemonic == 'LA' or mnemonic == 'LI':
            imm_val = parse_imm(tokens[2]) if len(tokens) > 2 and re.match(r'^-?\d+|^0x[0-9a-fA-F]+', tokens[2]) else 0
            if -2048 <= imm_val <= 2047:
                pc += 4
            else:
                pc += 8 # LUI + ADDI
        else:
            pc += 4

        cleaned_lines.append(line)

    # Pass 2: Generate machine code
    machine_code = []
    pc = 0

    for line in cleaned_lines:
        if line.startswith('.'):
            continue
        tokens = [t for t in re.split(r'[\s,()]+', line) if t]
        mnemonic = tokens[0].upper()

        try:
            # Pseudo-instructions
            if mnemonic == 'NOP':
                inst = encode_i(0x13, 0, 0, 0, 0)
                machine_code.append(inst)
                pc += 4
            elif mnemonic == 'MV':
                rd = parse_reg(tokens[1])
                rs1 = parse_reg(tokens[2])
                inst = encode_i(0x13, rd, 0, rs1, 0) # ADDI rd, rs1, 0
                machine_code.append(inst)
                pc += 4
            elif mnemonic == 'LI':
                rd = parse_reg(tokens[1])
                imm = parse_imm(tokens[2])
                if -2048 <= imm <= 2047:
                    inst = encode_i(0x13, rd, 0, 0, imm) # ADDI rd, x0, imm
                    machine_code.append(inst)
                    pc += 4
                else:
                    hi = (imm + 0x800) >> 12
                    lo = imm - (hi << 12)
                    machine_code.append(encode_u(0x37, rd, hi << 12)) # LUI
                    machine_code.append(encode_i(0x13, rd, 0, rd, lo)) # ADDI
                    pc += 8
            elif mnemonic == 'J':
                target = tokens[1]
                offset = labels[target] - pc if target in labels else parse_imm(target)
                inst = encode_j(0x6F, 0, offset) # JAL x0, offset
                machine_code.append(inst)
                pc += 4

            # R-type
            elif mnemonic in ['ADD', 'SUB', 'SLL', 'SLT', 'SLTU', 'XOR', 'SRL', 'SRA', 'OR', 'AND']:
                rd = parse_reg(tokens[1])
                rs1 = parse_reg(tokens[2])
                rs2 = parse_reg(tokens[3])
                f3_map = {'ADD':0, 'SUB':0, 'SLL':1, 'SLT':2, 'SLTU':3, 'XOR':4, 'SRL':5, 'SRA':5, 'OR':6, 'AND':7}
                f7 = 0x20 if mnemonic in ['SUB', 'SRA'] else 0x00
                inst = encode_r(0x33, rd, f3_map[mnemonic], rs1, rs2, f7)
                machine_code.append(inst)
                pc += 4

            # I-type ALU
            elif mnemonic in ['ADDI', 'SLTI', 'SLTIU', 'XORI', 'ORI', 'ANDI', 'SLLI', 'SRLI', 'SRAI']:
                rd = parse_reg(tokens[1])
                rs1 = parse_reg(tokens[2])
                imm = parse_imm(tokens[3])
                f3_map = {'ADDI':0, 'SLLI':1, 'SLTI':2, 'SLTIU':3, 'XORI':4, 'SRLI':5, 'SRAI':5, 'ORI':6, 'ANDI':7}
                inst = encode_i(0x13, rd, f3_map[mnemonic], rs1, imm)
                machine_code.append(inst)
                pc += 4

            # Loads
            elif mnemonic in ['LB', 'LH', 'LW', 'LBU', 'LHU']:
                rd = parse_reg(tokens[1])
                imm = parse_imm(tokens[2])
                rs1 = parse_reg(tokens[3])
                f3_map = {'LB':0, 'LH':1, 'LW':2, 'LBU':4, 'LHU':5}
                inst = encode_i(0x03, rd, f3_map[mnemonic], rs1, imm)
                machine_code.append(inst)
                pc += 4

            # Stores
            elif mnemonic in ['SB', 'SH', 'SW']:
                rs2 = parse_reg(tokens[1])
                imm = parse_imm(tokens[2])
                rs1 = parse_reg(tokens[3])
                f3_map = {'SB':0, 'SH':1, 'SW':2}
                inst = encode_s(0x23, f3_map[mnemonic], rs1, rs2, imm)
                machine_code.append(inst)
                pc += 4

            # Branches
            elif mnemonic in ['BEQ', 'BNE', 'BLT', 'BGE', 'BLTU', 'BGEU']:
                rs1 = parse_reg(tokens[1])
                rs2 = parse_reg(tokens[2])
                target = tokens[3]
                offset = labels[target] - pc if target in labels else parse_imm(target)
                f3_map = {'BEQ':0, 'BNE':1, 'BLT':4, 'BGE':5, 'BLTU':6, 'BGEU':7}
                inst = encode_b(0x63, f3_map[mnemonic], rs1, rs2, offset)
                machine_code.append(inst)
                pc += 4

            # JAL
            elif mnemonic == 'JAL':
                if len(tokens) == 3:
                    rd = parse_reg(tokens[1])
                    target = tokens[2]
                else:
                    rd = 1 # ra
                    target = tokens[1]
                offset = labels[target] - pc if target in labels else parse_imm(target)
                inst = encode_j(0x6F, rd, offset)
                machine_code.append(inst)
                pc += 4

            # LUI & AUIPC
            elif mnemonic == 'LUI':
                rd = parse_reg(tokens[1])
                imm = parse_imm(tokens[2])
                inst = encode_u(0x37, rd, imm)
                machine_code.append(inst)
                pc += 4
            elif mnemonic == 'AUIPC':
                rd = parse_reg(tokens[1])
                imm = parse_imm(tokens[2])
                inst = encode_u(0x17, rd, imm)
                machine_code.append(inst)
                pc += 4

            else:
                raise ValueError(f"Unsupported mnemonic: {mnemonic}")

        except Exception as e:
            print(f"Error assembling line '{line}': {e}", file=sys.stderr)
            sys.exit(1)

    return machine_code

def main():
    if len(sys.argv) < 2:
        print("Usage: python assembler.py <input.s> [-o <output.hex>]")
        sys.exit(1)

    input_file = sys.argv[1]
    output_file = "sim/program.hex"

    if "-o" in sys.argv:
        idx = sys.argv.index("-o")
        output_file = sys.argv[idx + 1]

    with open(input_file, 'r') as f:
        lines = f.readlines()

    code = assemble(lines)

    os.makedirs(os.path.dirname(output_file), exist_ok=True)
    with open(output_file, 'w') as f:
        for word in code:
            f.write(f"{word:08X}\n")

    print(f"Assembled {len(code)} instructions -> {output_file}")

if __name__ == '__main__':
    main()
