# ============================================================================
# RISC-V Assembly Program: Memory-Mapped AI Accelerator Dot Product Demo
# ============================================================================
# Description:
#   Configures hardware MAC accelerator at 0x10000000 to compute vector dot product:
#   Vector A at 0x100: [3, 4]
#   Vector B at 0x200: [5, 6]
#   Expected Result: 3*5 + 4*6 = 39 (0x27) stored to data memory at 0x300.
# ============================================================================

.text
.globl main

main:
    # 1. Base address of MAC Accelerator registers
    LUI  t0, 0x10000      # t0 = 0x10000000

    # 2. Vector configuration parameters
    LI   t1, 0x100        # t1 = 0x00000100 (ADDR_A)
    LI   t2, 0x200        # t2 = 0x00000200 (ADDR_B)
    LI   t3, 2            # t3 = 2 (COUNT)
    LI   t4, 1            # t4 = 1 (COMMAND = 1 to START)

    # 3. Configure Accelerator Registers
    SW   t1, 4(t0)        # Write ADDR_A register (offset 0x04)
    SW   t2, 8(t0)        # Write ADDR_B register (offset 0x08)
    SW   t3, 12(t0)       # Write COUNT register (offset 0x0C)

    # 4. Trigger Hardware Computation
    SW   t4, 0(t0)        # Write COMMAND register (offset 0x00)

poll_loop:
    # 5. Poll STATUS register until done bit (bit 1) is set
    LW   t5, 16(t0)       # Read STATUS register (offset 0x10)
    ANDI t6, t5, 2        # Mask bit 1 (done flag)
    BEQ  t6, zero, poll_loop # Loop if done == 0

    # 6. Read Accumulated Result
    LW   a0, 20(t0)       # Read RESULT_L register (offset 0x14)

    # 7. Store Result to Data Memory
    LI   a1, 0x300        # Data Memory target address 0x300
    SW   a0, 0(a1)        # Store final result 39 to dmem[0x300]

end:
    J    end              # Infinite loop end
