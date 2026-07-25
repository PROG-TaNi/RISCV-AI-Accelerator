# ============================================================================
# Branch Instructions Test Program
# ============================================================================

.text
.globl main

main:
    ADDI x1, x0, 10
    ADDI x2, x0, 10
    BEQ  x1, x2, target
    ADDI x3, x0, 99     # Skipped
target:
    ADDI x3, x0, 42     # x3 = 42
