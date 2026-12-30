# TanuX — portable platform and dock roadmap

Owner direction, 2026-12-21: retain native Game Boy Color GB/UNIX and add an independently bootable native 32-bit x86 edition, initially targeting the IBM ThinkPad 380ED. Application source, data and SDK semantics should work across targets; existing GBX SM83 executables should eventually run in a PC compatibility environment. The optional ESP32 GB Dock becomes a two-way link to vintage PCs and a field console tool for authorized network administration.

For current PC progress see [platform parity](PLATFORM-PARITY.md). The dock is a bench design. Keep V11 memory, supervision, desktop work and physical GBC validation ahead of dock integration. See the [Rev C1 decision record](dock/README.md) and [test status](dock/VALIDATION.md). No cross-version binary or save preservation promise before 1.0. PC is not required for standalone GBC acceptance.

## Portable platform milestones

| Milestone | Scope and acceptance |
|---|---|
| P0 — common contract | Audit SDK/APIs, fixed-width types, errors, filesystem and stream behavior, executable metadata, GUI logical controls, raw hardware assumptions. Preserve current GBC build. |
| P1 — native PC core | 32-bit freestanding C + x86 assembly, BIOS boot in QEMU then IBM 380ED; VGA text, keyboard, timer/PIC, serial 16550A, physical allocator. Boot via spare disk or floppy, not existing disk. |
| P2 — processes/files | Protected mode, paging, ring-3 programs, syscall dispatch, file descriptors, process identity, scheduling; IDE block driver, scalable filesystem with equivalent logical namespace. Import/export GBUFS, not fixed cartridge geometry. |
| P3 — cross-build SDK | Build same C app for SM83 and i386, architecture-tagged executables, loader validation, eventually multi-architecture packages. Test G-Shell, GBTop, file utilities, scripts and documents on both. |
| P4 — PC desktop | GBUI semantic controls with native VGA/VBE renderer, pointing device, keyboard, higher resolution and optional windows. Preserve GBC full-screen constraints. |
| P5 — compatibility | SM83 interpreter in x86 process, GBX loader, equivalent calls and bank/memory model; direct hardware-dependent apps may require fuller emulation. Test actual GBX, not arbitrary ROM compatibility. |

## Optional Dock (0.8)

| Milestone | Scope and acceptance |
|---|---|
| D0 — active serial adapter | ESP32-S3, Pico link controller, gated GBC level translation, independent regulated power and a full TRSF3238E DE-9 DCE interface. Verify cable continuity, scope signals, power-off safety and loopback before connecting valuable hardware. |
| D1 — framed common link | Synchronous GBC PHY to UART, version/capabilities, CRC, lengths, sequence/ACK, bounded buffering, credit flow control, timeouts and reconnect; both ROM profiles and hardware. |
| D2 — two-host services | Independent dock-backed internet sessions and peer transfers from either native client. Support a companion client for vintage PCs later. List, push and pull documents and compatible GBX files. Check integrity and confirm overwrites before publishing staged data. |
| D3 — field terminal | Native GBC terminal with raw dock UART mode, selectable baud/data/parity/stop/flow; VT100 subset, CR/LF, control keys, deliberate BREAK, scrollback, opt-in logs, keyboard support. Test authorized lab routers/switches and console adapters. |

P0 and hardware research may proceed independently of active regression testing. D0/D1 don't require the PC OS. No changes to current release numbering or compatibility policy.

## Dock serial topology and safety

The [Rev C1 hardware plan](dock/HARDWARE.md) supersedes the direct ESP32
link concept. The Pico handles synchronous link timing and input. A short
3.3 V UART with RTS/CTS links it to the ESP32-S3. An independent UART
connects the ESP32-S3 to the laptop through a TRSF3238E and female DE-9.
Either host can join or leave independently.

Game Boy Color link is 5 V logic, full-duplex synchronous with separate clock;
ThinkPad RS-232 is asynchronous with positive and negative voltages.
Never connect either directly to ESP32 GPIO or to each other. Power the
dock from its own regulated supply, not GBC link VCC, DTR or RTS. Use
directional translators and power-off isolation, prevent backfeeding with
either unit off, common signal ground in non-isolated setup. Scope and
continuity-test actual cable/connector orientation first.

GBC socket pins from Pan Docs (actual cable may cross SI/SO): 2 SOUT to
dock receive, 3 SIN from dock transmit, 5 SCK to dock clock input (GBC sole
clock master in first revision), 6 ground. Leave pin 1 VCC and pin 4 P14
unused for power/data; avoid driving SCK from both sides.

PC-link DE-9 recommendation: female DCE wiring, pin 2 TX from transceiver,
pin 3 RX into transceiver, pin 5 signal ground. This supports ordinary
straight-through male-to-female extension cable to ThinkPad DTE. For field
console, provide appropriate DTE/DCE adapter or separate/selectable DTE
port with output contention prevention; typical console cables expect a
PC-style DTE host. RJ45 serial pinouts differ by manufacturer and are not
Ethernet. Verify each equipment manual. Wire all nine contacts for the PC and qualify RTS/CTS. Never draw power from modem lines.

Initial GBC serial 8192 Hz, 1024 B/s theoretical; 9600 8N1 UART ~960 B/s
and 115200 8N1 ~11520 B/s. Real framed link is slower than raw; measure,
buffer bursts, apply credits/backpressure, and qualify CGB fast serial
before use. Raw field terminal and framed PC transfer modes are separate;
never interpret device output as dock control. For the future raw console, start at 9600 8N1 with configurable flow control. The PC bench target is 115200 8N1 with RTS/CTS. Optional local logs (avoid passwords/secrets),
deliberate BREAK, control keys, external keyboard. USB-only console
requires separate verified USB host hardware/software, not a passive cable.
Authorized lab validation first.

## References

- IBM 380ED PSREF: https://macdat.net/files/pdf/ibm/psref/thinkpad_380ed.pdf
- Pan Docs link pins: https://github.com/gbdev/pandocs/blob/master/src/External_Connectors.md
- Game Boy serial signaling: https://dhole.github.io/post/gameboy_serial_1/
- TI RS-232 levels: https://www.ti.com/lit/an/slla544/slla544.pdf
- TI TRSF3238E: https://www.ti.com/lit/ds/symlink/trsf3238e.pdf
- Direction-controlled translator example: https://www.ti.com/product/SN74LVC2T45
- Espressif hardware design: https://docs.espressif.com/projects/esp-hardware-design-guidelines/en/latest/esp32/schematic-checklist.html
- Juniper console: https://www.juniper.net/documentation/us/en/hardware/mx960/topics/task/port-mx960-console-aux-connecting.html
- Cisco Catalyst console: https://www.cisco.com/c/en/us/support/docs/switches/catalyst-6000-series-switches/10600-9.pdf
- FUZIX architecture: https://github.com/EtchedPixels/FUZIX
