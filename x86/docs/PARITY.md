# TanuX PC program and command parity

The Game Boy catalog in `docs/PROGRAM-CATALOG.md` is the reference.
This table records what the PC image does. Packed presence is not
proof: a row that says Packed still needs the focused test or
`hwtest` check named in the note. QEMU is not ThinkPad validation.

"In build" means `x86/Makefile` compiles the named source. That build
and its tests had not run when these rows were written. The three
converted programs keep their earlier names.

## Factory programs

| Game Boy program | PC status | Note |
|---|---|---|
| `allocdemo` | Not packed | Native bump-allocator demo; no portable C |
| `args` | Packed as `args` | Same source as `sdargs`; C-007 rename still queued |
| `bankdemo` | Not applicable | No Game Boy mapper banks |
| `basename` | Packed | Unchanged `c_sdk/ports/basename.c` |
| `bigdemo` | Not applicable | Banked image demonstration |
| `capture` | Not packed yet | Source now uses `O_WRONLY\|O_CREAT`; next slice |
| `cbank` | Not applicable | Multi-bank C demonstration |
| `cblock` | Compiled, not packed | Source now uses `O_RDWR\|O_CREAT`; packing is a later slice |
| `cfile` | Compiled, not packed | Source now uses `O_RDWR\|O_CREAT`; packing is a later slice |
| `chello` | Packed | Unchanged `c_sdk/examples/chello.c` |
| `cmp` | Packed | Unchanged `c_sdk/ports/cmp.c` |
| `diagdisk` | Not applicable | Internal SD/disk diagnostic |
| `diagfs` | Not applicable | Internal filesystem diagnostic |
| `diagpeer` | Not applicable | Internal IPC diagnostic peer |
| `diagsram` | Not applicable | Internal mapper/SRAM diagnostic |
| `dirname` | Packed | Unchanged `c_sdk/ports/dirname.c` |
| `desk` | Packed | Graphical; Compact mode not built yet |
| `files` | Packed | Processes place shows `Unavailable` (no `/proc`) |
| `fileview` | Packed | Run in preview pending a `fileview.c` change |
| `fileops` | Packed | Unchanged `c_sdk/sdcc/fileops.c` |
| `filecopy` | Packed | Unchanged; `GB_COPY_MAX` 65520 |
| `guidemo` | Packed | Unchanged `c_sdk/sdcc/guidemo.c` |
| `edit` | Packed | 20×18 doubled map; does not call `gb_console_size` |
| `notes` | Packed | Unchanged `c_sdk/sdcc/notes.c` |
| `notesmenu` | Packed | Unchanged `c_sdk/sdcc/notesmenu.c` |
| `false` | Packed | Unchanged `c_sdk/ports/false.c` |
| `fardemo` | Not applicable | Far-call demonstration |
| `filedemo` | Not packed | Native file example; no portable C in this tree |
| `fmtdemo` | Packed | Unchanged `c_sdk/examples/fmtdemo.c` |
| `gbtop` | Packed; text screen | Graphical parts still 20×18. Input audit pending |
| `grep` | Packed | Unchanged `c_sdk/ports/grep.c` |
| `gsh` | Packed | Boot shell; kernel-shell fallback kept |
| `head` | Packed | Unchanged `c_sdk/ports/head.c` |
| `hello` | Packed PC loader example | C-007: Game Boy native hello is a different program |
| `hwtest` | Packed PC source | C-100d; Game Boy `hwtest` is cartridge-only |
| `procdemo` | Packed | Unchanged; `sched.sh` on the test image. Legacy PID fixtures are only there |
| `readline` | Packed | Unchanged `c_sdk/examples/readline.c` |
| `sdargs` | Packed | Factory name for `c_sdk/sdcc/args.c` |
| `sdcmp` | Packed | SDCC twin of `cmp` |
| `sdcp` | Packed | Factory name for `c_sdk/sdcc/copy.c` |
| `sddata` | Packed | Unchanged `c_sdk/sdcc/initialized.c` |
| `sdfmt` | Packed | Factory name for `formattest.c` |
| `sdhello` | Packed | Unchanged `c_sdk/sdcc/hello.c` |
| `sdstream` | Packed | Unchanged `c_sdk/sdcc/streamtest.c` |
| `sduniq` | Packed | SDCC twin of `uniq` |
| `sdwc` | Packed | SDCC twin of `wc` |
| `storcheck` | Not applicable | Game Boy SRAM/SD storage trace |
| `streamdemo` | Packed | Unchanged `c_sdk/examples/streamdemo.c` |
| `strings` | Packed | Unchanged `c_sdk/ports/strings.c` |
| `sum` | Packed | Unchanged `c_sdk/sdcc/ports/sum.c` |
| `tail` | Packed | Unchanged `c_sdk/ports/tail.c` |
| `termdemo` | Packed | 20×18 doubled map; does not call `gb_console_size` |
| `topworker` | Packed | Unchanged `c_sdk/sdcc/gbtop_worker.c` |
| `tracepool` | Not applicable | Internal full-pool diagnostic |
| `true` | Packed | Unchanged `c_sdk/ports/true.c` |
| `uniq` | Packed | Unchanged `c_sdk/ports/uniq.c` |
| `cat` | Packed | Unchanged `c_sdk/sdcc/cat.c` |
| `echo` | Packed | Unchanged `c_sdk/sdcc/echo.c` |
| `paint` | Packed | Graphical |
| `pg` | In build; run pending | Unchanged `c_sdk/sdcc/pg.c`; `pager.sh`, `manual.sh`, `pipes.sh`, `hwtest` |
| `pwd` | Packed | Unchanged `c_sdk/sdcc/pwd.c` |
| `reboot` | In build; run pending | Unchanged `c_sdk/sdcc/reboot.c`; `GB_REBOOT_CONFIRM` 0; `power.sh`, `persist.sh`, `hwtest.sh` |
| `shutdown` | In build; run pending | Unchanged `c_sdk/sdcc/shutdown.c`; kernel halt if power-off fails; `power.sh`, `persist.sh` |
| `ls` | Packed | Unchanged; columns at 80 |
| `sh` | Packed | Unchanged `c_sdk/sdcc/sh.c` |
| `sort` | Packed | Unchanged `c_sdk/sdcc/sort.c` |
| `wc` | Packed | Unchanged `c_sdk/ports/wc.c` |
| `install` | Not packed | Needs `gb_publish`, which the PC SDK does not have |
| `recovery` | Not applicable | Native recovery internals |
| `upper` | Not packed | Only `apps/upper.gbh`; no portable C source |

PC-only packed names in the user inventory: `screen`, `input`,
`store` and the PC `hwtest`. `copy` is the shared `copy.c` under a
second name. Test-only fixtures are not user inventory (C-102); see
the design checkpoint below.

## Command behaviour

| Command | Game Boy | PC | Note |
|---|---|---|---|
| `pg FILE` | `--More--` / `(END)` / `(END) more files`; last page waits | Same strings; 24 text rows at 80 columns | Shared source; size from `gb_console_size` |
| `pg` stdin | 2048 bytes; the next gives `Out of memory`, exit 1 | 4096 bytes; byte 4097 gives the same | `PG_STDIN_MAX` (C-044); `pipes.sh`, `hwtest` |
| `pg` missing file | `Unable to open`, exit 2 | Same | `pager.sh`, `hwtest` |
| `pg` keys | A/Right, Down/Up/Left, B; Space, Enter, `b`, `q` | Same shared keys. Esc currently also quits | Temporary C-012 map. Native PC controls pending |
| `b` after Space then Enter | Previous page of `ROWS-1` lines, top = 1 | Same | Step history of the old PC pager is gone |
| short file | Waits at `(END)` | Same | Old PC pager returned at once |
| `reboot` | `reboot yes` | Plain `reboot`; `yes` ignored | C-055d; `GB_REBOOT_CONFIRM` 0 |
| `shutdown` | Two-line safe-to-turn-off, then wait | Power-off, or kernel halt sentence | Shared source; `gb_power` success does not return |
| Refused power | `Reboot denied` / `Shutdown denied`, exit 1 | Same, outside G-Shell or after a failed save | `power.sh`, `persist.sh` |
| `hwtest` work files | `/home/hwtest.*` may be overwritten | Only in a new `/home/hwt.d`; a taken name gives `Cannot use folder`, exit 1. Paint, Notes and File browser write `hwpaint.gfx`, `hwnotes.txt` and `hwfiles.txt` there, not in `/home` | C-100d; PC review requirement; `hwtest-dir.sh`, run pending |
| `ls /usr/bin` | Catalog programs, including internal `diag*` helpers | Catalog programs and PC-only user programs; no test fixtures | C-102; `inventory.sh`, `hwtest` `Ramdisk`; run pending |
| `proc_root`, `proc_peer` | Not in the catalog; `tests/test_relocation.py` builds them | Not in `/usr/bin` | Fixed-PID fixtures, only in the PC test image; `inventory.sh` |
| `gbtop` | Full-screen Game Boy monitor | Packed text screen, 20×18 doubled | Input audit pending; graphical parts remaining |

## Input audit (pending qualification)

Owner input revision 2026-12-26. The old public PC mapping
Enter=A, Esc=B, bare Ctrl=Start, bare Alt=Select is superseded for
ordinary applications. PC apps will use native controls. Escape is
not a universal Back key. Handheld fallback and default Game Boy
joypad controls for games stay. `docs/OWNER-INPUT-PLAN-20261226.md`
is not in this worktree, so this slice does not change the live map.

GBTop first: packed `gbtop` draws `gb_cell` without
`gb_console_size`, so it still uses the 20×18 doubled map. It reads
`gb_key` button bits. On the PC those bits still come from the
temporary key-to-button map. Keyboard and mouse hints in GBTop are
not re-audited as native controls yet.

Remaining ordinary applications still use that temporary map:
Desk, Files, Notes, Paint, `edit`, `termdemo`, `pg`, G-Shell, and
the GBUI helpers. Games keep the Game Boy joypad mapping as the
default. Input parity stays pending until qualification.

## Design checkpoint

Details are in [RAMDISK.md](RAMDISK.md). Counts come from reading the
packing list; the build and `inventory-test` had not run.

| | User image | Test image |
|---|---|---|
| Packed items, of 80 | 64 | 79 |
| Packed IDs | 32–95 | 32–110 |
| Packed bytes, of 327,680 | Not measured | Not measured |

Packed IDs end at 111 even at the cap. Writable IDs are 112–239 and
the root ID is 255, so the ranges do not overlap.
`make -C x86 inventory-test` measures the bytes and writes
`build/INVENTORY.json`.

The 15 test-only fixtures in `x86/tests/fixtures.list` are packed only
into `build/gbunix-test.img`. The ten tests that use them, or that
expect the listing with them, boot that image with unchanged checks.
`hwtest.sh` stays on the user image and starts `topworker &` as its
background job. `hwtest` fails on the test image by design, because
its `Ramdisk` check refuses fixtures.
