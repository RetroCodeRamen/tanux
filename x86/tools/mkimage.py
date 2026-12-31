#!/usr/bin/env python3
"""Check the PC disk and memory layout and write the floppy image.

  mkimage.py kernel LAYOUT KERNEL.BIN < `readelf -sW kernel.elf`
      Print the free bytes for kernel code. Fail below MIN_FREE.
  mkimage.py image LAYOUT BUILD_DIR OUT [RAMDISK]
      Fail if areas overlap or a part does not fit, else write OUT.
      RAMDISK, when given, takes the place of BUILD_DIR/ramdisk.img.

LAYOUT is build/layout.sh, made from x86/layout.mk.
"""
import os
import pathlib
import sys

SEC = 512
MIN_FREE = 4096
MIN_RAMDISK = 320 * 1024
MIN_SAVE = 512 * 1024

# Name of the file, name of its place in the layout.
PARTS = (("stage2.bin", "STAGE2"), ("splash.bin", "SPLASH"),
         ("splash.dat", "SPLASH_DATA"), ("kernel.bin", "KERNEL"),
         ("ramdisk.img", "RAMDISK"))


def read_layout(path):
    lines = pathlib.Path(path).read_text("ascii").split()
    return {k: int(v, 0) for k, v in (line.split("=") for line in lines)}


def kernel_check(lay, size, symbols):
    """The kernel has two limits: its disk window, and memory, which it
    shares with BSS and stack."""
    end = None
    for line in symbols:
        words = line.split()
        if words and words[-1] == "_kernel_end":
            end = int(words[1], 16)
    if end is None:
        sys.exit("layout: no _kernel_end in the symbol table")
    window = lay["KERNEL_SECTORS"] * SEC
    room = lay["RAMDISK_LOAD_PHYS"] - lay["KERNEL_PHYS"]
    used = end - lay["KERNEL_PHYS"]
    print("MEASURE: kernel.bin %d B of %d B (%d B free)"
          % (size, window, window - size))
    print("MEASURE: kernel memory with BSS and stack %d B of %d B (%d B free)"
          % (used, room, room - used))
    free = min(window - size, room - used)
    if free < MIN_FREE:
        sys.exit("layout: only %d B free for the kernel, %d B needed; "
                 "see x86/layout.mk" % (free, MIN_FREE))


def no_overlap(what, areas):
    """AREAS are (name, start, size)."""
    areas = sorted(areas, key=lambda a: a[1])
    for (name, start, size), (after, begin, _) in zip(areas, areas[1:]):
        if start + size > begin:
            sys.exit("layout: %s: %s overlaps %s" % (what, name, after))


def layout_check(lay):
    slot = lay["SAVE_SLOT_SECTORS"]
    slot0 = lay["SAVE_SLOT0_LBA"]
    disk = [(name, lay[name + "_LBA"], lay[name + "_SECTORS"])
            for _, name in PARTS]
    disk += [("stage1", 0, 1), ("power flag", lay["POWER_FLAG_LBA"], 1),
             ("save flag", lay["SAVE_FLAG_LBA"], 1), ("copy 0", slot0, slot),
             ("copy 1", slot0 + slot, slot),
             ("end of disk", lay["DISK_SECTORS"], 0)]
    no_overlap("disk", disk)
    low = [("boot blocks", lay["BOOT_MMAP_ADDR"], 0x1000),
           ("boot scratch", lay["BOOT_SCRATCH_PHYS"], SEC),
           ("stage1", lay["STAGE1_PHYS"], SEC),
           ("stage2", lay["STAGE2_PHYS"], lay["STAGE2_SECTORS"] * SEC),
           ("ramdisk", lay["RAMDISK_LOAD_PHYS"], lay["RAMDISK_MAX_BYTES"]),
           ("scrollback", lay["VGA_SB_PHYS"], lay["VGA_SB_BYTES"])]
    splash = [("splash", lay["SPLASH_PHYS"], lay["SPLASH_SECTORS"] * SEC),
              ("splash data", lay["SPLASH_DATA_PHYS"],
               lay["SPLASH_DATA_SECTORS"] * SEC)]
    # The kernel is loaded over the splash data once the splash is done.
    no_overlap("memory during the splash", low + splash)
    no_overlap("memory during the kernel load",
               low + splash[:1] + [("kernel", lay["KERNEL_PHYS"],
                                    lay["KERNEL_SECTORS"] * SEC)])
    if lay["RAMDISK_MAX_BYTES"] < MIN_RAMDISK:
        sys.exit("layout: less than 320 KiB for programs")
    if (lay["DISK_SECTORS"] - lay["SAVE_FLAG_LBA"]) * SEC < MIN_SAVE:
        sys.exit("layout: less than 512 KiB for saved files")
    for at in (lay["SAVE_FLAG_LBA"], slot0, slot):
        if at % lay["CYLINDER_SECTORS"]:
            sys.exit("layout: the save area is not on whole cylinders")


def build_image(lay, build, out, ramdisk=None):
    layout_check(lay)
    image = bytearray(lay["DISK_SECTORS"] * SEC)
    image[:SEC] = (build / "boot.bin").read_bytes()
    if len(image) != 1474560 or image[510:512] != b"\x55\xaa":
        sys.exit("layout: not a bootable 1,474,560-byte image")
    read = 1
    for name, place in PARTS:
        part = ramdisk if ramdisk and place == "RAMDISK" else build / name
        data = part.read_bytes()
        at = lay[place + "_LBA"] * SEC
        if not 0 < len(data) <= lay[place + "_SECTORS"] * SEC:
            sys.exit("layout: %s has %d B, its place %d B"
                     % (name, len(data), lay[place + "_SECTORS"] * SEC))
        image[at:at + len(data)] = data
        read += (len(data) + SEC - 1) // SEC
    # A test may be reading the old image: replace it in one step.
    new = out.with_name(out.name + ".new")
    new.write_bytes(image)
    os.replace(new, out)
    print("MEASURE: the boot reads %d sectors before the kernel starts"
          % (read + 1))  # and the power flag


def main():
    if len(sys.argv) == 4 and sys.argv[1] == "kernel":
        kernel_check(read_layout(sys.argv[2]),
                     pathlib.Path(sys.argv[3]).stat().st_size, sys.stdin)
    elif len(sys.argv) == 5 and sys.argv[1] == "image":
        build_image(read_layout(sys.argv[2]), pathlib.Path(sys.argv[3]),
                    pathlib.Path(sys.argv[4]))
    elif len(sys.argv) == 6 and sys.argv[1] == "image":
        build_image(read_layout(sys.argv[2]), pathlib.Path(sys.argv[3]),
                    pathlib.Path(sys.argv[4]), pathlib.Path(sys.argv[5]))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
