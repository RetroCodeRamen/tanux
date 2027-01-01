# TanuX v0.7.4.4 — Safe hardware checks

**Start with a fresh save and a spare floppy.** Both save layouts changed.
Keep the old ROM or disk image with its matching save. Make a backup before
testing. Older Game Boy saves with different program IDs are refused, and
the PC reports incompatible saves instead of loading them. Use the previous
build to open your old data. This release provides no automatic migration.

## PC • experimental P4f3

**If you use 0.7.4.3, avoid running `hwtest` on disks with important files.**
Its guided checks could overwrite or delete `/home/hwpaint.gfx`,
`/home/hwnotes.txt` or `/home/hwfiles.txt`. In 0.7.4.4 the checks work
inside a fresh `/home/hwt.d` and refuse a name already in use. The report
still goes to `/home/hwtest.log`. Keep a copy of any report you need.

The PC also gets a larger kernel area, mailbox support for `procdemo`,
foreground Ctrl+C handling and shared versions of `pg`, `reboot` and
`shutdown`. The user floppy leaves internal test fixtures out of the
program list. PC controls and application coverage are still in progress.

Use G-Shell for ordinary work. In the fallback kernel shell, `run` can
silently drop arguments after the seventh and still report success.
Keep argument text within 37 bytes and avoid long lines. A fix is pending.

## Game Boy Color • alpha

Desk shows a page counter. Moving 13 SDK examples out of the ROM leaves
56 built-in programs and frees 13 program slots. The examples remain
available in the source tree. The boot check guards against mismatched
factory program IDs. Use the 128 KiB ROM or the 32 KiB variant to match
your cartridge, with a matching fresh save.

## Trying the PC edition

Use a copy of `tanux-pc-p4f3-0.7.4.4.img` in QEMU with a Pentium CPU,
32 MiB of RAM and BIOS floppy boot. To make a physical boot disk, use a
spare 1.44 MB floppy. Writing the image erases the destination. Verify
the drive first. Never select a hard disk.

- On Linux, if the floppy drive is `/dev/fd0`, use
  `sudo dd if=tanux-pc-p4f3-0.7.4.4.img of=/dev/fd0 bs=512 conv=fsync`.
- On Windows, select the image and the floppy drive in RawWrite and write
  the image. Copying the file onto a formatted disk will not boot it.

Boot from the floppy, press a key at the splash and type `desk` in G-Shell.
Use `shutdown` and wait for the save to finish before ejecting the disk.

## Validation

This release has no new physical hardware validation. PC tests use QEMU.
The last documented ThinkPad 380ED confirmation covers the older P4b3c.
See the [qualification record](https://github.com/RetroCodeRamen/tanux/blob/v0.7.4.4/docs/QUALIFICATION-0.7.4.4.md)
and verify downloads with `gbunix-0.7.4.4-SHA256SUMS.txt`.
