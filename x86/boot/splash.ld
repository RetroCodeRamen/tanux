/* Real-mode TanuX splash stage. The Makefile passes SPLASH_PHYS. */
OUTPUT_FORMAT(elf32-i386)
ENTRY(_start)

SECTIONS
{
    . = SPLASH_PHYS;
    .text : { *(.text) *(.rodata) *(.data) }

    /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame) }
}
