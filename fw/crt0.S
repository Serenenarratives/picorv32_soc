.section .text.init
.global _start

_start:
    /* 1. Initialize stack pointer to 0x0001_00FC */
    lui  sp, %hi(_stack_top)
    addi sp, sp, %lo(_stack_top)

    /* 2. Copy initialized .data from ROM to SRAM */
    la   t0, __data_load
    la   t1, __data_start
    la   t2, __data_end
data_copy:
    bgeu t1, t2, data_done
    lw   t3, 0(t0)
    sw   t3, 0(t1)
    addi t0, t0, 4
    addi t1, t1, 4
    j    data_copy
data_done:

    /* 3. Zero-initialize .bss in SRAM */
    la   t1, __bss_start
    la   t2, __bss_end
bss_clear:
    bgeu t1, t2, bss_done
    sw   x0, 0(t1)
    addi t1, t1, 4
    j    bss_clear
bss_done:

    /* 4. Jump to C application */
    call main

_exit:
    j    _exit
