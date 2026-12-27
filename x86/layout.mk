# Where everything is, on the floppy and in low memory. This is the only
# place that says so. The Makefile includes this file and writes the values to
#   build/layout.h    for the kernel
#   build/layout.inc  for the boot code
#   build/layout.sh   for the tests and tools/mkimage.py
# mkimage.py stops the build when two areas overlap or something does not fit.
# Nothing has a fixed place: change a size here and the rest moves along.
# See docs/BOOT.md.

calc = $(shell echo $$(( $(1) )))

# ---- floppy, in 512-byte sectors, in the order in which they are read ----
DISK_SECTORS := 2880
# Two tracks. Each part of the save area starts on a cylinder.
CYLINDER_SECTORS := 36

STAGE2_LBA := 1
STAGE2_SECTORS := 8
SPLASH_LBA := $(call calc,$(STAGE2_LBA)+$(STAGE2_SECTORS))
SPLASH_SECTORS := 8
SPLASH_DATA_LBA := $(call calc,$(SPLASH_LBA)+$(SPLASH_SECTORS))
SPLASH_DATA_SECTORS := 16
# One sector that only the power tests fill in (docs/POWER.md).
POWER_FLAG_LBA := $(call calc,$(SPLASH_DATA_LBA)+$(SPLASH_DATA_SECTORS))
KERNEL_LBA := $(call calc,$(POWER_FLAG_LBA)+1)
KERNEL_SECTORS := 256
RAMDISK_LBA := $(call calc,$(KERNEL_LBA)+$(KERNEL_SECTORS))
RAMDISK_SECTORS := 640
SAVE_FLAG_LBA := $(call calc,($(RAMDISK_LBA)+$(RAMDISK_SECTORS)+$(CYLINDER_SECTORS)-1)/$(CYLINDER_SECTORS)*$(CYLINDER_SECTORS))
SAVE_SLOT0_LBA := $(call calc,$(SAVE_FLAG_LBA)+$(CYLINDER_SECTORS))
# Two saved copies share the rest of the disk.
SAVE_SLOT_SECTORS := $(call calc,($(DISK_SECTORS)-$(SAVE_SLOT0_LBA))/2/$(CYLINDER_SECTORS)*$(CYLINDER_SECTORS))

# ---- memory below 1 MiB ----
BOOT_DRIVE_ADDR := 0x0500
BOOT_MMAP_ADDR := 0x5000
BOOT_RAMDISK_ADDR := 0x5400
BOOT_POWER_ADDR := 0x5420
# The splash program runs here; much later the power-off code does.
SPLASH_PHYS := 0x6000
POWER_RM_STUB := 0x6000
# One sector for the power flag, below the real-mode stack.
BOOT_SCRATCH_PHYS := 0x7000
# The BIOS chose this one. The real-mode stack grows down from it.
STAGE1_PHYS := 0x7C00
STAGE2_PHYS := 0x8000
# Kernel image, BSS and stack are one area from here to the ramdisk.
KERNEL_PHYS := 0x9000
# Used only before the kernel is loaded over it.
SPLASH_DATA_PHYS := 0x10000
RAMDISK_LOAD_PHYS := 0x40000
RAMDISK_MAX_BYTES := $(call calc,$(RAMDISK_SECTORS)*512)
# Console scrollback: 400 lines of 80 two-byte cells (kernel/vga.h).
VGA_SB_PHYS := 0x90000
VGA_SB_BYTES := 64000

LAYOUT_NAMES := DISK_SECTORS CYLINDER_SECTORS STAGE2_LBA STAGE2_SECTORS \
                SPLASH_LBA SPLASH_SECTORS SPLASH_DATA_LBA SPLASH_DATA_SECTORS \
                POWER_FLAG_LBA KERNEL_LBA KERNEL_SECTORS RAMDISK_LBA \
                RAMDISK_SECTORS SAVE_FLAG_LBA SAVE_SLOT0_LBA SAVE_SLOT_SECTORS \
                BOOT_DRIVE_ADDR BOOT_MMAP_ADDR BOOT_RAMDISK_ADDR \
                BOOT_POWER_ADDR SPLASH_PHYS POWER_RM_STUB BOOT_SCRATCH_PHYS \
                STAGE1_PHYS STAGE2_PHYS KERNEL_PHYS SPLASH_DATA_PHYS \
                RAMDISK_LOAD_PHYS RAMDISK_MAX_BYTES VGA_SB_PHYS VGA_SB_BYTES
