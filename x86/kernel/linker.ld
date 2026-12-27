/* Flat 32-bit kernel loaded by stage2. The Makefile passes KERNEL_PHYS and
 * RAMDISK_LOAD_PHYS from x86/layout.mk. */
ENTRY(_start)

PHDRS
{
    rx PT_LOAD FLAGS(5); /* R-E */
    rw PT_LOAD FLAGS(6); /* RW- */
}

SECTIONS
{
    . = KERNEL_PHYS;
    _kernel_start = .;

    .text : {
        *(.text.entry)
        *(.text*)
    } :rx

    .rodata : { *(.rodata*) } :rx

    .data : { *(.data*) } :rw

    .bss : {
        _bss_start = .;
        *(.bss*)
        *(COMMON)
        _bss_end = .;
    } :rw

    . = ALIGN(16);
    . += 16384;
    _stack_top = .;
    _kernel_end = .;

    /* The console scrollback is above the ramdisk, outside this image. */
    ASSERT(_kernel_end <= RAMDISK_LOAD_PHYS, "kernel overlaps ramdisk load window")

    /DISCARD/ : {
        *(.comment)
        *(.note*)
        *(.eh_frame)
    }
}
