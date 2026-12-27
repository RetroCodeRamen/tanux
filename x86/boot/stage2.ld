/* Bounded real-mode stage2. The Makefile passes STAGE2_PHYS. */
OUTPUT_FORMAT(elf32-i386)
ENTRY(_start)

SECTIONS
{
    . = STAGE2_PHYS;
    .text : { *(.text) *(.rodata) *(.data) }

    /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame) }
}
