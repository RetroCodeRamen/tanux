# Rev C1 bench record and hardware checklist

[Design decisions](README.md) · [Hardware](HARDWARE.md) · [Parts](PARTS.md)

**2026-12-29.** The next evidence needed is a real ThinkPad COM1 boot log. Keep the serial experiment in its separate worktree. This documentation adds no runtime changes. All physical gates remain open.

## Serial experiment

The isolated patch was tested against [3eb7996](https://github.com/RetroCodeRamen/tanux/commit/3eb7996a4cf9f7f1f0b33c02533e57835834ee50). Identify the patch by SHA-256 `a81208d5088f4f074b6bc37b6ad8b2339d41853750e8d6b4716c8d55f3e76a8e`. Results below apply only to the tested experiment.

At 115,200 baud and 8N1 a byte takes about 87 µs and a 16-byte FIFO fills in 1.39 ms. The original immediate read after writing 0xAE could report a missing UART. The experiment waits for LSR bit 0 in both [splash.S](../../x86/boot/splash.S) and [serial.c](../../x86/kernel/serial.c), with bounded timeouts and modem control restoration. The splash uses a 16-bit loop and C calls `wait_lsr(0x01)`.

After PIC setup, enable dedicated IRQ4 receive and line status interrupts with a four-byte FIFO trigger. Drain at most 64 bytes per interrupt. The ring has 255 usable slots. Drop RTS at 192 and restore it at 96. The peer must honor CTS. Record errors even when diagnostic transmission reads LSR first. The consumer uses `serial_try_read()` for a byte, −1 for empty and −2 for discontinuity. On loss discard the partial frame, resynchronize and request a retry.

| Check | Observed result | Remaining evidence |
|---|---|---|
| C UART model | Reproduced the old false negative with 87 simulated µs. Patched ready, delayed, absent and wrong-byte cases passed. | One simulated µs per status read. Verify real timing in both boot stages. |
| Kernel and boot | `make -C x86 kernel smoke splash-test` passed in the patched worktree. QEMU reported `serial: COM1 16550A ready` and entered the shell. | Physical cold and warm boots. |
| IRQ4 stream | Temporary QEMU consumer with timer interrupts active matched 262,144 bytes in 24.21 s. Used 16-byte bursts with 1 KiB checkpoints. | This probe replaced the shell. Test with real dock, shell and concurrent load. |
| Queue model | 1 MiB passed with separate RTS, overflow, line error and restart checks. | Check interrupt latency, IRQ sharing and actual CTS response. |
| Decoder model | Rejected 16,384 frames with injected log text, wrong sessions and stale sequences. Clean retries recovered 1 MiB intact. | Integrate and test both clients and ESP firmware. No live file transfer was performed. |
| Kernel window | 89,592 → 90,040 bytes out of 90,112. **72 bytes remain** in this build. | Check every build and review the loader layout before adding more kernel code. Keep framing outside the kernel. |

### Boot and framing rules

Keep the dock silent until an explicit PC HELLO. Unsolicited bytes can dismiss the splash. Ignore unframed fault logs. A binary transmitter must preserve bytes exactly. The diagnostic writer inserts CR before LF.

The bench receiver uses 0x7E delimiters. Escape 0x7E and 0x7D with 0x7D followed by the byte XOR 0x20. The unescaped body contains version 1 (u8), nonzero session (u32), sequence (u16), length (u8), 0–64 payload bytes and CRC-16/CCITT-FALSE (u16 over the preceding body). Multibyte values are little-endian. Reset on timeout, line loss or disconnect. Renew the session before sequence wrap. CRC detects accidental damage. File authorization and final integrity checks are separate requirements.

## CAD evidence

The six study meshes passed edge-pair and volume checks. OpenSCAD reported simple solids for the revised parts. The `interference`, `key_gap`, `button_check` and `seat_check` modes in [Battery-study.scad](cad/Battery-study.scad) produced empty intersections. Intended contact surfaces used a 0.001 mm test offset. Connector depth, wiring, PCB fit, strength and tolerance remain unverified. Only the two inert gauges are released for print.

## Build order

- [ ] **1. ThinkPad.** Test the patched build on the laptop. Record any bare-port runs separately. Repeat with the dock attached and verify the actual cable and RTS/CTS.
- [ ] **2. Simulated handheld.** Start the Pico with an 8,192 Hz fixture including pauses and first-bit checks. Add the ESP32-S3 over the short UART using current-limited bench power.
- [ ] **3. Power-off isolation.** Keep link VCC open. Exercise the gated return path only on the fixture. Measure every unpowered line with both shutdown orders, missing clock, reset, programming power and missing supplies. Check each part's limits before attaching a real Game Boy.
- [ ] **4. Power measurements.** Record average watts and peak battery-equivalent current through startup, Wi-Fi association, SD writes and USB removal. Get written supplier ratings and verify the proposed margin before selecting a pack.
- [ ] **5. Charger.** Evaluate the BQ25630EVM with a source/sink battery simulator. Test limits, absent pack, watchdog, NTC faults, stuck bus, thermal cutoff and USB loss. Force both Pico requests high with USB absent and verify no accessory power or backfeed. Requalify any fallback.
- [ ] **6. Mechanical work in parallel.** Print only the two gauges. Measure the real console, controls, mounting and cable clearances before authorizing enclosure prototypes. Use inert masses for load tests.
- [ ] **7. Schematic review.** Freeze the pin map after checking the actual modules. Review reset states, fault logic, charger choice, thermal design, antenna clearance, harness, layout constraints and test points.
- [ ] **8. Prototype carrier.** Hold item 80 until steps 1–7 pass. Repeat electrical, mechanical and closed-case tests on assembled hardware before any production decision.

## Proposed acceptance targets

Agree these targets with the builder. They are neither results nor component ratings. Log the hardware revision, software commit, fixture, instruments, load, environmental conditions, measurements and exceptions for each run.

| Gate | Pass condition |
|---|---|
| PC startup | 10 cold + 10 warm boots with dock attached. All 20 report COM1 ready, no unexpected input or splash dismissal. Verify every modem line. |
| Concurrent services | Test each host alone and both together. Fetch distinct pages while typing. List, push and pull 1 MiB in each direction. Compare hashes after reopening. Inject logs, stale frames, interrupted writes and disconnects. Zero silent loss or false commits. Preserve existing files, the remaining session and local service during Wi-Fi loss. |
| Input | At least 1,000 events from switch closure to handheld queue during transfer. p95 ≤ 50 ms, maximum ≤ 100 ms, zero lost taps. |
| Runtime | Once separately cleared for powered testing, run both links and Wi-Fi at 23 ± 2 °C and a recorded 2.5 W average. At least 5 h to clean shutdown in each of three cycles. Report the shortest. |
| Off drain | USB removed, 23 ± 2 °C, settle 10 minutes. Average ≤ 100 µA over 24 h including wake pulses. Verify button and USB wake. |
| Closed case | At 35 °C ambient or higher intended maximum, log until stable for 30 minutes. Local module air target ≤ 60 °C and always below 65 °C. Maintain 5 °C margin inside written pack charge and discharge limits. |
| Bridge and SD | Padded 10 N load at centre and corners for 30 s. Deflection ≤ 0.5 mm, no set, contact or witness marks. 25 successful SD cycles with left button fitted. |
| Cradle | Weighted replica first. Cable pull 3 N for 10 s each way, button load 5 N. No tip, ejection or permanent movement. Temporary shift ≤ 1 mm. Check real controls gently. |
| Drop | Inert mass-matched assembly only. One 0.5 m drop per face onto plywood. Inspect after each. No loose fasteners, broken supports, sharp edges or bay intrusion. |

At 8,192 clocks/s the raw ceiling is 1,024 bytes/s per direction. One 64-byte payload occupies 62.5 ms. Try eight-byte bursts (7.8 ms before overhead) and prioritize input between them. Allow at least 1,024 seconds per 1 MiB direction before framing or retries.
