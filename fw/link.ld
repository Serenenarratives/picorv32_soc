ENTRY(_start)

MEMORY {
    ROM  (rx)  : ORIGIN = 0x00000000, LENGTH = 8K
    SRAM (rwx) : ORIGIN = 0x00010000, LENGTH = 256
}

SECTIONS {
    .text : {
        . = ALIGN(4);
        *(.text.init)
        *(.text*)
        *(.rodata*)
        . = ALIGN(4);
    } > ROM

    __data_load = LOADADDR(.data);
    .data : {
        . = ALIGN(4);
        __data_start = .;
        *(.data*)
        . = ALIGN(4);
        __data_end = .;
    } > SRAM AT > ROM

    .bss : {
        . = ALIGN(4);
        __bss_start = .;
        *(.bss*)
        *(COMMON)
        . = ALIGN(4);
        __bss_end = .;
    } > SRAM

    _stack_top = 0x000100FC;
}
