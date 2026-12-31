# TanuX PC P3a read-only ramdisk

This note documents the P3a ramdisk used to list and print a few factory
files from the kernel shell. It is a read-only packed image on the BIOS
floppy. It is not GBUFS, not a writable filesystem, and not a claim that
G-Shell already runs on the PC build.

QEMU success is not ThinkPad validation. No physical disk is written.

## Image placement

The ramdisk has the 640 sectors (320 KiB) from LBA 290, directly after
the kernel window. `x86/layout.mk` defines this place; the whole floppy
is described in [BOOT.md](BOOT.md). The place does not depend on the size
of the kernel binary. The build stages files in `x86/build/rootfs/`, and
`x86/tools/mkramdisk.py` packs them, without the test fixtures, into
`x86/build/ramdisk.img`. `x86/tools/mkimage.py` puts
that image in its place and rejects a ramdisk larger than 320 KiB.

Stage1 loads only stage2. Stage2 uses BIOS INT 13h, one sector at a
time, to load the kernel and then the ramdisk.

## On-disk / in-memory format

All fields are little-endian. The host tool and `kernel/ramdisk.h` share
this layout.

Header, 32 bytes:

| Offset | Size | Field |
|---|---|---|
| 0 | 4 | magic `TRD1` (`0x31445254`) |
| 4 | 2 | version `1` |
| 6 | 2 | file count, at most 80 |
| 8 | 4 | directory offset, always 32 |
| 12 | 4 | `image_bytes`, unpadded payload size |
| 16 | 4 | flags, currently 0 |
| 20 | 12 | reserved, currently 0 |

Directory entries follow immediately, 32 bytes each:

| Offset | Size | Field |
|---|---|---|
| 0 | 16 | name, NUL-padded, at most 15 characters |
| 16 | 4 | payload offset from the start of the image |
| 20 | 4 | payload length in bytes |
| 24 | 4 | CRC32 of the payload (IEEE, same as Python `zlib.crc32`) |
| 28 | 4 | reserved, currently 0 |

File payloads follow the directory in sorted name order. The host tool
pads the written image to a 512-byte sector. Stage2 reads `image_bytes`
from the first sector and loads only the sectors needed for that size.
The conventional copy is capped at 320 KiB and must stay inside
`0x00040000`–`0x0008FFFF`.

Stage2 also writes a boot-info block at `0x00005400`:

| Offset | Field |
|---|---|
| 0 | magic `RDK1` (`0x314B4452`) |
| 4 | conventional physical address `0x00040000` |
| 8 | loaded `image_bytes`, or 0 on failure |
| 12 | status: 0 loaded, 1 unavailable |
| 16 | ramdisk LBA (`RAMDISK_LBA`, 290) |

## Kernel handling

After the retained P2c–P2f diagnostics, the kernel:

1. Maps the conventional ramdisk window as supervisor identity pages.
   Those pages are below 1 MiB and are not PMM-owned.
2. Checks the boot-info block, magic, version, directory bounds, name
   rules, non-overlapping payloads, and per-file CRC32.
3. Allocates PMM pages above 1 MiB, copies the validated image into those
   pages, and rechecks CRC32 on the high copy.
4. Serves `ls` and `cat` from the high copy.

On bad magic, bad CRC, a missing boot-info block, or a failed stage2
load, the kernel prints a clear `ramdisk:` message, prints
`ramdisk: disabled`, leaves the free-page count unchanged, and still
enters the interactive shell. `ls` and `cat` then report that the
ramdisk is unavailable.

The kernel frees only PMM pages it allocated for the high copy. It does
not free conventional memory, boot structures, or pages it does not own.
A failed copy releases the pages allocated for that attempt.

`ls` prints each name and size. `cat NAME` prints at most 1024 bytes and
replaces non-printable bytes other than tab and newline with `.`.
`help` lists every kernel-shell command:
`commands: help echo clear mem uptime version ls cat run gsh reboot shutdown`.

Shipped files:

- `x86/rootfs/README.TXT`
- `x86/rootfs/motd.txt` (includes `Type pg /MANUAL.TXT for the manual.`
  and `hwtest tests this PC.`; exactly 128 bytes, which is all the boot
  syscall demo prints, so a longer motd is cut off at boot)
- `x86/rootfs/MANUAL.TXT` (80-column packed PC user manual; no test text)
- `x86/rootfs/input.conf`, `screen.conf` and `store.conf`, the generated
  `version`, and the programs of `/usr/bin`

## User image and test image

Design checkpoint of 2026-12-26 (C-102). Test-only fixtures are listed in
`x86/tests/fixtures.list` and are kept out of the user inventory:

| Image | Ramdisk | Contents | Built by |
|---|---|---|---|
| `build/gbunix.img` | `build/ramdisk.img` | User inventory only | `make -C x86` |
| `build/gbunix-test.img` | `build/ramdisk-test.img` | The same files plus every fixture | `make -C x86 test-image` |

Both images have the same boot code, splash and kernel. The test image is
for the automated tests and is never shipped.

| Fixtures | Used by |
|---|---|
| `badhdr`, `sm83gbx`, `badarch`, `toobig` (loader rejects) | `loader.sh` |
| `fault` (status 255) | `loader.sh`, `spawn.sh` |
| `spawn`, `nest`, `orphan` | `spawn.sh` |
| `sched`, `proc_root`, `proc_peer` | `sched.sh` |
| `jobloop` (`jobloop &`, `jobloop PID`, `tree`, `probe SIB PID`) | `jobs.sh` |
| `ovfill` (`ovfill disk` leaves a 512 KiB `/home/big`) | `writefs.sh`, `persist.sh` |
| `conprobe`, `conprobe grid` | `console.sh` |
| `pgwrap.txt` (`x86/tests/fixtures/pgwrap.txt`) | `pager.sh` |

`textapps.sh` and `scrollback.sh` also boot the test image, because they
expect its exact `/usr/bin` listing. All other tests boot the user image.
A new fixture goes into `fixtures.list`, and the test that uses it boots
`gbunix-test.img` from a target that depends on `test-image`.

### Inventory and file IDs

Counted from the packing list in `x86/Makefile`. This count was made by
reading; no build ran when it was written.

| | User image | Test image |
|---|---|---|
| Packed items (cap 80) | 64 | 79 |
| In `/usr/bin` | 57 | 72 |
| Free items | 16 | 1 |
| Packed IDs used | 32–95 | 32–110 |

| ID range | Use |
|---|---|
| 1–7 | Fixed directories (`kernel/ns.c`) |
| 32–111 | Packed files, `32 + index`, up to the 80-file cap |
| 112–239 | Writable layer, 128 entries (`kernel/overlay.h`) |
| 255 | Root directory |

The ranges do not overlap, also at the cap. `kernel/ns.c` refuses to
compile otherwise.

Packed bytes need a build. `make -C x86 inventory-test` measures both
images and prints `MEASURE:` lines with items, bytes and IDs, and writes
the size of every file to `build/INVENTORY.json`. The last recorded
measurement is older: 75 files, 205,312 bytes (2026-12-25). The cap is
320 KiB (327,680 bytes).

The test image has one free item. Before more than one program is added,
the tests that expect its exact listing must be updated, and the test
image must leave out some user programs or the ID layout must grow.

## Checks

`make -C x86 inventory-test` (`x86/tests/inventory.sh`) measures both
images, checks the ID ranges and the split, then boots the user image and
compares `ls -l /usr/bin` with the measured list.

`make -C x86 test` includes `x86/tests/ramdisk.sh`. That focused QEMU
test boots the normal image, requires `ls` names and `cat` contents,
checks `free_after + pages == free_before`, then boots a deliberately
corrupted copy built only under `x86/build/` and requires CRC rejection
plus shell continuity.

Independent coordinator measurement is still required before RESULTS.md
may record P3a PASS.

## Limitations

The history below predates the split: fixtures it calls packed are now
only in the test image.

- Read-only packed files; no directories, paths, create, write, or unlink
- Names are at most 15 characters; at most 80 files; image at most 320 KiB
- P3b adds public `open`/`read`/`readdir` on this packed image; names
  remain basenames and files remain read-only
- P3c packs host-built `hello` and `fault` plus reject fixtures and
  loads i386 images with kernel-shell `run`
- P3d also packs SDK-built `chello`, `echo`, and `cat`
- P3e also packs `spawn`, `nest`, and `orphan` for the spawn/wait regression
- P3f also packs SDK-built `gsh` from unchanged `c_sdk/sdcc/gsh.c`
- Boot runs G-Shell when `gsh` is present; the kernel shell remains the fallback console
- P3h synthesizes a read-only directory view and per-process CWD over
  this packed image; kernel-shell `ls`/`cat` stay a flat packed-file view.
  See [NS.md](NS.md)
- P3i raises the packed-file cap from 16 to 32 and adds `gbtop`, `ls`,
  `pwd`, `sort`, `args`, `sdhello`, `termdemo`, and `formattest`
- The Makefile builds `reboot` and `shutdown` from unchanged
  `c_sdk/sdcc/` sources and packs them under those names
- The Makefile builds `pg` from unchanged `c_sdk/sdcc/pg.c`
- PC-only `sched` is packed from `x86/user/sched.c`. The packed-file
  cap is 48 names so that probe can ship
- This jobs slice also packs unchanged `procdemo`, `proc_root`, and
  `proc_peer`, plus PC-only `jobloop` from `x86/user/jobloop.c`
- Portable command-line slice packs unchanged `grep`, `head`,
  `tail` and `wc` from `c_sdk/ports/` through the generic
  `CSDK_CLI` Makefile list. See [PARITY-NOTES.md](PARITY-NOTES.md)
- Later command-line slice raises the packed-file cap from 48 to
  80 names and packs unchanged `uniq`, `cmp`, `sum`, `strings`,
  `basename`, `dirname`, `true` and `false`. See
  [PARITY-NOTES.md](PARITY-NOTES.md)
- The packed image byte cap is 320 KiB so those eight programs
  still fit. Splash LBAs moved after the larger ramdisk extent.
- Later command-line slice packs unchanged `sdwc`, `sdcmp`,
  `sduniq` and `sdargs` from the same Game Boy sources as
  `wc`, `cmp`, `uniq` and `args`. See
  [PARITY-NOTES.md](PARITY-NOTES.md)
- Later command-line slice packs unchanged `sdcp`, `sdfmt`
  and `sddata` from `c_sdk/sdcc/copy.c`, `formattest.c` and
  `initialized.c`. The TRD1 cap stays 80 names and 320 KiB.
  See [PARITY-NOTES.md](PARITY-NOTES.md)
- Later command-line slice packs unchanged `fmtdemo`,
  `readline`, `sdstream` and `streamdemo`. The TRD1 cap stays
  80 names and 320 KiB. See [PARITY-NOTES.md](PARITY-NOTES.md)
- Display slice packs PC-only `screen` from `x86/user/screen.c`.
  The TRD1 cap stays 80 names and 320 KiB
- Input slice packs `/etc/input.conf` and PC-only `input` from
  `x86/user/input.c`. The TRD1 cap stays 80 names and 320 KiB
- Store slice packs PC-only `store` from `x86/user/store.c`.
  The TRD1 cap stays 80 names and 320 KiB
- Console slice packs PC-only `conprobe` from `x86/user/conprobe.c`
  (67 packed names). The TRD1 cap stays 80 names and 320 KiB
- Self-test slice packs `hwtest` from `x86/user/hwtest.c` (69 packed
  names). The TRD1 cap stays 80 names and 320 KiB
- Boot slice packs the generated text file `version`, shown as
  `/boot/version` (70 packed names). The TRD1 cap stays 80 names and
  320 KiB
- GBUI slice packs unchanged `guidemo` (71 packed names). The TRD1 cap
  stays 80 names and 320 KiB
- Desk slice packs unchanged `desk` (72 packed names). The TRD1 cap stays
  80 names and 320 KiB
- Paint slice packs unchanged `paint` (73 packed names). The TRD1 cap stays
  80 names and 320 KiB
- Notes slice packs unchanged `notes` and `notesmenu` (75 packed names). The
  TRD1 cap stays 80 names and 320 KiB
- Files slice packs unchanged `files`, `fileview` and `fileops` (78 packed
  names). The TRD1 cap stays 80 names and 320 KiB
- Pipes slice packs unchanged `topworker` (79 packed names). The TRD1 cap
  stays 80 names and 320 KiB
- Jobs slice packs unchanged `procdemo`, `proc_root` and `proc_peer`,
  plus PC-only `jobloop`. A recount of the ramdisk list is 79 packed
  names, so one name stays free
- Inventory slice moves 15 test fixtures to the test image (64 packed
  names in the user image, 79 in the test image). The TRD1 cap stays
  80 names and 320 KiB
- Conventional load occupies `0x00040000` and assumes the kernel image,
  BSS, and stack stay below that address. The 400-line VGA scrollback
  ring lives at `0x00090000`, after the maximum ramdisk extent
- Floppy INT 13h only; no hard-disk driver
- QEMU is not ThinkPad validation
- Physical removable-media boot remains an owner-only test
