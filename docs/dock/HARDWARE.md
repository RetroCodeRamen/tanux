# Rev C1 hardware and fit study

[Dock overview](README.md) · [Parts](PARTS.md) · [Validation](VALIDATION.md)

These are schematic inputs and CAD assumptions. Confirm every component variant, pin direction, power state and connector drawing on the actual hardware before layout. Rev C1 replaces the earlier direct ESP32 link, wide expansion bus, power plan and flat easel.

## Two independent host interfaces

| Path | Proposed hardware and checks |
|---|---|
| Handheld | Trace the intact cable. On the console side use SO 2, SI 3, SCK 5 and ground 6. Leave VCC 1 and P14 4 open. A cable may cross data lines. The Game Boy is the only clock source. |
| Into the Pico | Buffer 5 V SO and SCK with an SN74LVC2G17 powered at 3.3 V. Start with 8,192 Hz and verify long pauses, first-bit timing and reset. |
| Back to the handheld | TXU0101 translates SI from 3.3 V to 5 V. Pull OE low. Require power good, a valid clock window (SN74LVC1G123) and firmware arm through SN74LVC1G11. Keep the physical disable jumper open until fixture qualification. A running timer can outlive console power. |
| Keyboard | M5Stack CardKB v1.1, 5 V, I²C0 at 100 kHz, address 0x5F. TCA9406 level translation. Check pull-ups and isolation. |
| Pointer | PIM447 at 3.3 V, I²C1 address 0x0A. Ball press is middle click. Debounce the two side switches. Isolate the ball branch from power management faults. |
| Controller link | Short 3.3 V UART with shared ground and crossed TX/RX and RTS/CTS. Start at 115,200 8N1. Block backfeed if either controller is off. |
| Laptop | Dedicated ESP UART through a [TRSF3238E](https://www.ti.com/lit/ds/symlink/trsf3238e.pdf) at 3.3 V. Use five drivers and three receivers. Start fixture checks at 9,600 8N1. Qualify PC operation at 115,200 8N1 with RTS/CTS. |

Use a **female DE-9, wired as DCE**. From the PC's perspective the dock drives 2 RXD, 8 CTS, 6 DSR, 1 DCD and 9 RI. It receives 3 TXD, 7 RTS and 4 DTR. Pin 5 is signal ground. Verify all nine contacts, direction, electrical polarity and ground offset. Never connect RS-232 to logic pins or power the dock from either host. An eight-contact RJ45 console lead cannot carry nine independent connections. Reserve it for a separately mapped subset. Keep it away from Ethernet.

## Proposed assignments at reset

Signals follow the listed pin order. Enforce the states with bias resistors, isolation and hardware gating before firmware starts. Check pin multiplexing on the selected module and development board.

| ESP32-S3-WROOM-1-N16R8 GPIO | Function | Required startup state |
|---|---|---|
| 4, 5, 6, 7 | UART1 TX, RX, RTS, CTS to PC transceiver | TX high, receive inputs biased, RTS inactive, drivers disabled |
| 8, 9, 10, 11 | PC DTR in, DSR out, DCD out, RI out | Sense DTR, deassert outputs accounting for inversion |
| 12, 13, 14, 15 | UART2 TX, RX, RTS, CTS to Pico | TX high, inhibit flow until both rails valid |
| 16, 17, 18, 21, 38 | SD clock, MOSI, MISO, CS, detect | Clock low, CS high, detect pulled up, check CMD/DAT pulls |
| 1, 2, 47, 48 | Expansion SDA, SCL, GPIO A, GPIO B | High impedance, isolator off, check board LED on 48 |

21 signals allocated. Reserve 0/3/45/46 for straps, 19/20 for USB, 43/44 for debug UART, 35–37 for PSRAM and 39–42 for debug.

| Pico GP | Function | Required startup state |
|---|---|---|
| 0, 1, 2, 3 | UART0 TX, RX, CTS, RTS to ESP | Inhibit transmit until both ready |
| 4, 5, 6, 7 | I²C0 keyboard SDA/SCL, I²C1 power and ball SDA/SCL | 3.3 V pulls, translator off, ball isolated |
| 8, 9, 10, 11 | SO in, clock in, SI data out, arm | Inputs at link, arm pulled low, SI disconnected |
| 12, 13 | Left and right switches | Pull high, switches to ground |
| 14, 15, 16, 17 | Power, handheld, laptop and Wi-Fi LEDs | Active high, pull low |
| 18, 19, 20, 21 | 3.3 V and 5 V requests, respective active-low faults | Requests low, faults pulled up to Pico I/O |
| 22, 26, 27, 28 | Charge permit, system hold, power key, combined power alert | Permit and hold low, key and open-drain alert high, hardware wake and fault override |

All 26 exposed Pico GPIO are assigned. Recheck [ESP module limits](https://www.espressif.com/sites/default/files/documentation/esp32-s3-wroom-1_wroom-1u_datasheet_en.pdf) and [RP2040 functions](https://datasheets.raspberrypi.com/rp2040/rp2040-datasheet.pdf) before freezing the map.

### Keyed 2 × 10 expansion connector

| Pins | Assignment |
|---|---|
| 1, 2, 8, 12, 20 | Ground |
| 3, 4 | USB-only regulated 3.3 V, protected USB 5 V respectively |
| 5, 6 | SDA, SCL |
| 18, 19 | GPIO A, GPIO B |
| 7, 9, 10, 11, 13, 14, 15, 16, 17 | No connection |

Mark both ends C1. Reject old accessories and hot plugging. Take both switched rails from protected USB upstream of the charger, with a separate 3.3 V accessory regulator. Keep them isolated from SYS, the pack and both core rails. Require valid USB, current headroom, a Pico request and no latched fault. Pull enables low and isolate data on power loss. At 200 mA on 3.3 V and 300 mA on 5 V, allow about 455 mA upstream at 85% conversion. Reserve at least 600 mA on a verified 3 A source and test inrush. A stuck Pico must never enable expansion on battery.

## Power and battery decision

Prefer protected USB-C at 5 V advertising 3 A. Provide ESD, inrush limiting, reverse blocking and fault cutoff. Compare the [BQ25630](https://www.ti.com/lit/ds/symlink/bq25630.pdf) 30-ball charger with integrated CC detection against the 18-pin [BQ25622](https://www.ti.com/product/BQ25622) plus [TUSB320LAI](https://www.ti.com/product/TUSB320LAI). Only one device owns CC. Requalify startup, current limits and thermals for the alternate design.

- Boot the supervisor first, with charge inhibited and loads off. Run without a pack on a qualified source. Prioritize system load, budget accessories at the jack and reduce charging first. On weak USB shed accessories and defer radio startup. Recheck each attach. Disable OTG and higher voltages.
- Feed Pico VSYS from SYS through controlled reverse blocking. Isolate programmer power and unpowered I/O. Use TPS63802 for the 3.3 V core and TPS61023 for the 5 V keyboard and SI rail.
- Evaluate a protected 1S 5 Ah pack with a keyed factory harness, NTC, fuse, polarity protection, disconnect and MAX17048 gauge. The [reference pack](https://www.batteryspace.com/polymer-li-ion-battery-3-7v-5ah-18-5wh-6-0a-rate-with-ntc-and-connector---un-approved-ndgr.aspx) has conflicting 6 A title and 5 A maximum figures. Neither establishes derated continuous current. Verify the complete harness and connector. See the [unsent supplier questions](Pack-RFQ.txt).
- Hold active-low charge enable high independently of firmware. Require pack validation, thermistor checks, permitted charge limits and register readback after reset or watchdog. Use independent fault shutdown, undervoltage cutoff, hysteresis and a latch. Flush storage before soft-off. Verify button and USB recovery.

**Sizing estimate.** The core allowance is 1.40 A × 3.3 V + 0.25 A × 5 V = 5.87 W. At a loaded 3 V and 75% efficiency that is 2.61 A, down from 3.57 A with expansion. The proposed continuous rating must exceed 1.25 times the greater of 2.61 A and the worst measured peak including uncertainty. Apply this margin to every part of the current path. The 3 V case is a calculation point, never a cutoff specification.

**Estimated runtime is 2.4–5.7 hours.** 5 Ah × 3.7 V × 90% usable × 85% conversion gives about 14.15 Wh. That yields 5.7 h at 2.5 W, 3.5 h at 4 W and 2.4 h at 5.87 W. Measure the complete system before choosing a pack.

## Mechanical changes

Open [Battery-study.scad](cad/Battery-study.scad) in OpenSCAD with [Pocket.scad](cad/Pocket.scad) and [Rev-B-reference.scad](cad/Rev-B-reference.scad) in the same directory. Use `mode="view"`. All dimensions are in mm from the front left underside. X runs right, Y rearward and Z up.

| Feature | C1 geometry | Physical checks still needed |
|---|---|---|
| Pocket | [Nintendo envelope](https://www.nintendo.com/de-at/Support/Fruhere-Konsolen/Technische-Daten-619585.html) 78 × 133.5 × 27.4. Inside width 79.5, walls 3, outside 85.5. Depth 29.5 before two 0.5 pads. Curved seat perpendicular to 12° back in side view. | Seat with batteries, cartridge and cable. Check play, rocking and controls. |
| Relief | 75 high rear rails, 58 central opening, open sides above 19. Pocket origin [95, 79, 34]. | Check battery door, link, volume, switch, IR and cartridge. Remove handheld for headphone or DC plugs. |
| CardKB | 84 × 54 module in 86 × 56 opening. A 4 thick bridge bears on tray rails outside the reserve. Keyboard underside Z 27.7, reserve top Z 18, clear gap under deck 5.7. | Verify module retention, cable path and loaded deflection. |
| microSD | Adafruit #4682 footprint 25.4 × 22.8, board thickness 3.5, Z 8–16 allowed, slot centre X 123. Bay gap 4.3. | Left switch overlaps in plan. Assumed Z 19 leaves 3 vertical. Test travel, wiring and ejection. |
| Case | Four M3 × 30 screws in 4 deep recesses. A 3 high head clears by 1 and tips reach Z 34. | Check nut engagement, pilot fit, tolerance and screw ends. |

[Wesk's BitBuilt shell scan](https://bitbuilt.net/forums/threads/gbc-console-scan.3832/) supplied a lower-edge profile. Centre each half separately, take the curved end as the bottom and find minima within ±0.26 mm of each lateral station on both sides. These samples informed the seat curve. The scan excludes the assembled fit, cartridge and cable. Scan noise exceeds the displayed precision.

| Distance from centre | 0 | 10 | 20 | 30 | 35 | 37 | 38 |
|---|---|---|---|---|---|---|---|
| Front rise | 0.00 | 0.31 | 1.32 | 2.99 | 4.33 | 5.68 | 6.81 |
| Back rise | 0.02 | 0.32 | 1.32 | 2.93 | 4.35 | 5.66 | 6.99 |

**Only print the inert [keepout](cad/fit/Keepout-88x75x14.stl) and [dummy](cad/fit/Dummy-78x65x9-5.stl).** Use them separately. The keepout starts at [18, 10, 4], with a 1 mm shim over the 3 mm floor. Clearance does not establish swelling allowance. The tray, lid, pocket and bridge remain on hold. No live cell goes into this study.
