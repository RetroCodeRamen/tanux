# TanuX Dock Rev C1 parts list

[Hardware](HARDWARE.md) · [Test gates](VALIDATION.md)

This is a quotation worksheet for one dock. C1 dispositions are applied directly to the 90 Rev B item numbers. C01–C18 cover the battery option and revised hardware. An item marked **Hold** needs further validation before purchase or fabrication. Choose one version of each alternative (01/02, 06/07, 15/16 and 37/38). Reuse common components between builds. Check included harnesses, actual packages and the final schematic before ordering. A set requires an itemized quote.

The Pico module stays in both builds. Keep the return jumper open and all accessory power off for the first fixture tests. Use the [C1 connector map](HARDWARE.md) exclusively.

## Controllers, controls and storage

| ID | Qty | Stage | Part | Requirement |
|---|---|---|---|---|
| 01 | 1 | Bench | [ESP32-S3 N16R8 dev board](https://geekworm.com/products/esp32-s3-dev-kit-n16r8-m) | 16 MB flash, 8 MB PSRAM. Confirm the pinout and power inputs. |
| 02 | 1 | Carrier | [ESP32-S3-WROOM-1-N16R8](https://www.espressif.com/sites/default/files/documentation/esp32-s3-wroom-1_wroom-1u_datasheet_en.pdf) | Wi-Fi module. Reserve antenna clearance on the PCB. |
| 03 | 1 | Common | [Raspberry Pi Pico • RP2040](https://www.raspberrypi.com/documentation/microcontrollers/pico-series.html) | Handles GBC link timing, both I²C buses and mouse buttons. |
| 04 | 1 | Common | [CardKB v1.1 • M5Stack U035-B](https://docs.m5stack.com/en/unit/Unit_CardKB_v1.1) | 5 V keyboard. Read at 0x5F on I²C0. |
| 05 | 1 | Common | Four-wire Grove harness | CardKB plug, 5 V, ground, SDA and SCL. Verify pin order. |
| 06 | 1 | Bench | [TCA9406 breakout](https://www.ti.com/product/TCA9406) | Keyboard I²C, 3.3 V and 5 V. Check fitted pull-ups. |
| 07 | 1 | Carrier | [TCA9406 IC](https://www.ti.com/product/TCA9406) | Use the IC directly with local bypass and enable bias. |
| 08 | 1 | Common | [Pimoroni PIM447 trackball](https://shop.pimoroni.com/products/trackball-breakout) | 3.3 V at 0x0A. Isolate the I²C1 trackball branch from power management. Press for middle click. |
| 09 | 1 | Common | Trackball harness | Use the fitted connector or soldered four-wire lead. |
| 10 | 2 | Common | Normally open pushbuttons | Momentary left and right clicks. Use GPIO pull-ups. |
| 11 | 2 | Fit | Button caps | Fit the two 20 × 14 mm pilot windows. Verify travel. |
| 12 | 4 | Common | Status LEDs | Power, handheld, laptop and Wi-Fi. Reuse lamps for charge and fault codes. |
| 13 | 4 | Common | LED series resistors | One per LED. Set resistance from LED drop and desired current. |
| 14 | 4 | Fit | Light pipes or bezels | Only if LEDs sit below the lid. Check 3.2 mm holes. |
| 15 | 1 | Bench | [Adafruit #4682 microSD board](https://www.adafruit.com/product/4682) | 3.3 V SPI. Slot centre X 123 mm. Verify detect and left-button clearance. |
| 16 | 1 | Carrier | microSD socket with detect | Front access with space for card insertion and removal. |
| 17 | 1 | Common | microSD card • 8–32 GB | Use a spare test card for interrupted-write trials. |
| 18 | 0–5 | Common | [10 kΩ SD pull-ups • 1%](https://docs.espressif.com/projects/esp-idf/en/stable/esp32s3/api-reference/peripherals/sd_pullup_requirements.html) | One on CMD and DAT0–3 where absent. Check breakout first. |

## Game Boy Color link

| ID | Qty | Stage | Part | Requirement |
|---|---|---|---|---|
| 19 | 1 | Common | [GBC link receptacle](https://store.kitsch-bent.com/products/gba-gbc-mgb-link-port) | Kitsch-Bent GBA/GBC/MGB port candidate. Match the cable and footprint. |
| 20 | 1 | Common | Link port daughterboard | Custom small PCB with anchors, ground and test pads. |
| 21 | 1 | Reuse | [GBC link cable](https://badd10de.dev/notes/gb-link-cables.html) | Keep your cable intact. Trace SI, SO, SCK and ground end to end. |
| 22 | 1 | Common | Four-way socket harness | Ground and three signals only. Leave VCC open. |
| 23 | 1 | Common | [SN74LVC2G17](https://www.ti.com/product/SN74LVC2G17) | 3.3 V dual Schmitt buffer on SO and SCK. Inputs accept 5 V. |
| 24 | 1 | Common | [TXU0101](https://www.ti.com/product/TXU0101) | 3.3 V to 5 V for SI. Keep OE low by default. |
| 25 | 1 | Common | [SN74LVC1G123](https://www.ti.com/product/SN74LVC1G123) | Retriggerable timer for the clock-present window. |
| 26 | 1 | Common | [SN74LVC1G11](https://www.ti.com/product/SN74LVC1G11) | Three-input AND for power good, clock and firmware arm. |
| 27 | 1 | Common | Timer resistor | Set with item 28 for the slowest qualified link clock. |
| 28 | 1 | Common | Timer capacitor | Choose with the timer data sheet. Verify pulse duration. |
| 29 | 1 | Common | 10 kΩ OE pull-down | Starting value at the translator enable pin. Verify reset state. |
| 30 | 1 | Common | SI series resistor footprint | Select the fitted value from edge and fault-current tests. |
| 31 | 1 | Common | Two-pin disable header | Open circuit must force OE low. Do not bypass the gate. |
| 32 | 1 | Common | Removable shunt | Fit only after bench checks. Keep off at first power-up. |
| 33 | 5 | Common | 100 nF bypass capacitors | Initial allocation for 23–26, one at each supply pin including both TXU rails. |
| 34 | 3 lines | Common | 5 V signal ESD protection | Low capacitance at link port. Match clamping to the circuit. |
| 35 | 4 | Bench | Logic IC adapter PCBs | One per IC in 23–26. Match package and pin pitch before ordering. |
| 36 | 1 | Bench | GBC signal fixture | Simulate clock, data and power loss before using a console. |

## Laptop serial and internal wiring

| ID | Qty | Stage | Part | Requirement |
|---|---|---|---|---|
| 37 | 1 | Bench | [Adafruit #3122 female DE-9](https://www.adafruit.com/product/3122) | Terminal breakout for testing all nine contacts. |
| 38 | 1 | Carrier | Panel-mount female DE-9 | Full DCE wiring. Check the shell opening and panel thickness. |
| 39 | 2 | Fit | DE-9 jack posts | Match cable screws, flange and case wall. Check included hardware. |
| 40 | 1 | Common | DE-9 male-to-female cable | Straight-through, all nine pins connected. Check before reuse. |
| 41 | 1 | Common | [TI TRSF3238EIPWR](https://www.ti.com/lit/ds/symlink/trsf3238e.pdf) | 3.3 V, five RS-232 drivers and three receivers. TSSOP-28. |
| 42 | 1 | Bench | [Adafruit #1208 adapter](https://www.adafruit.com/product/1208) | One TSSOP-28 board from the pack. Keep pump loops short. |
| 43 | 4 | Common | [220 nF • 25 V X7R](https://www.ti.com/lit/ds/symlink/trsf3238e.pdf) | Charge pump C1–C4 for 3.3 V ±0.3 V. Check DC bias. |
| 44 | 1 | Common | 100 nF • 16 V X7R | Local transceiver supply bypass. Place by the supply pin. |
| 45 | 8 lines | Common | RS-232 ESD protection | Allow bipolar swings. Select external protection after checking the IC rating. |
| 46 | 1 set | Common | Idle and mode bias resistors | Set driver inputs and FORCEON / FORCEOFF levels. Confirm polarity. |
| 47 | 1 | Common | [Serial port wiring set](https://www.ti.com/lit/ug/tidua07a/tidua07a.pdf) | All nine connections. Use traces if the connector is on the PCB. |
| 48 | 1 | Bench | DE-9 loopback fixture | Exercise TX/RX, RTS/CTS and modem status lines. |
| 49 | 1 | Bench | Five-wire controller harness | TX, RX, RTS, CTS and ground. Cross TX/RX and RTS/CTS. |
| 50 | 1 | Bench | Prototype interconnect PCB | Perfboard or small carrier for adapters. Keep logic runs short. |
| 51 | 1 set | Bench | 2.54 mm headers and sockets | Size strips for Pico, dev board and breakouts. Check fitted headers. |
| 52 | 1 set | Bench | Hookup wire and jumpers | Use current-rated supply leads and separate signal wiring. |
| 53 | 1 set | Bench | Programming cables | Data-capable leads to suit the ESP board and Pico. Isolate USB power. |
| 54 | 1 set | Carrier | Boot, reset and debug access | Provide ESP boot/reset, Pico RUN, programming pads and SWD access. |

## Power input and regulation

| ID | Qty | Stage | Part | Requirement |
|---|---|---|---|---|
| 55 | 1 | Bench | Current-limited 5 V supply | Use existing lab equipment if available. Set initial limits on dummy loads. |
| 56 | 1 | Bench | Regulated 3.3 V supply | Separate, protected rail for peripherals. Check peaks and common ground. |
| 57 | 1 | Carrier | USB-C wall supply | Dedicated 5 V source advertising 3 A. No higher voltage needed. |
| 58 | 1 | Carrier | USB-C to USB-C cable | Rated for at least 3 A. Check voltage drop under load. |
| 59 | 1 | Carrier | USB-C receptacle | 3 A minimum target. Check shell tabs and mounting depth. |
| 60 | 1 | Alternate | [TI TUSB320LAI](https://www.ti.com/product/TUSB320LAI) | Fallback only with BQ25622. Omit with BQ25630. |
| 61 | 1 set | Omit | Startup and CC control circuit | Omit separate CC decoder on BQ25630. Preserve low-load startup. Revisit for fallback. |
| 62 | 1 set | Carrier | USB-C transient protection | Cover VBUS and both CC pins. Coordinate with front-end voltage limits. |
| 63 | 1 | Carrier | [TI TPS25947 family eFuse](https://www.ti.com/product/TPS25947) | Verify reverse blocking, startup without a pack, dropout and limits with the selected charger. |
| 64 | 1 set | Carrier | eFuse programming network | Current-limit resistor, voltage thresholds and ramp capacitor. |
| 65 | 1 | Omit | [TI TPS62130 buck converter](https://www.ti.com/product/TPS62130) | Omit in C1. See C08 and C09. |
| 66 | 1 | Omit | Shielded power inductor | Omit in C1. See C10. |
| 67 | 1 set | Omit | Buck input and output capacitors | Omit in C1. See C10. |
| 68 | 1 set | Omit | Buck feedback and control | Omit in C1. See C10. |
| 69 | 1 | Carrier | [TI TPS3808 family supervisor](https://www.ti.com/product/TPS3808) | Review rail sequencing and thresholds. Add independent battery undervoltage protection. |
| 70 | 1 set | Carrier | Reset and isolation components | Delay capacitor, pull-ups and reset routing to EN, RUN and driver inhibit. |
| 71 | 1 set | Carrier | Module supply components | Include Pico VSYS reverse blocking and isolation from both programmer ports. |
| 72 | 1 set | Common | Local rail capacitors | Start with two 10 µF, 16 V X7R bulk parts. Add local bypass where missing. |

## Expansion and enclosure

| ID | Qty | Stage | Part | Requirement |
|---|---|---|---|---|
| 73 | 1 | Common | Keyed 2 × 10 IDC header | 2.54 mm pitch. Mark the revised pinout at both ends. |
| 74 | 1 | Common | 20-way IDC mating plug | Match key and polarity. Add a short ribbon for the test fixture. |
| 75 | 2 | Carrier | [TI TPS2553 switches](https://www.ti.com/product/TPS2553) | One per USB-only accessory rail. Pull low at reset. See C17. |
| 76 | 2 | Carrier | Current-limit resistors | One per switch. Verify tolerances at 0.20 A and 0.30 A targets. |
| 77 | 1 set | Carrier | Switch support components | EN pull-downs, fault pull-ups, rail capacitors and fault shutdown. |
| 78 | 1 set | Carrier | Expansion signal isolation | Isolate I²C and two GPIO on power loss, including a powered external module. |
| 79 | 1 set | Carrier | Expansion ESD and bias parts | Protect exposed lines. Check 3.3 V bus pulls and disabled states. |
| 80 | 1 | **Hold** | Main carrier PCB | Do not order until stages 1–7 pass. Include RF clearance, ground plane and test points. |
| 81 | 1 | **Hold** | Tray | 190 × 140 × 24 mm. Add bosses after component placement. Integral bridge rails. |
| 82 | 1 | **Hold** | Lid | 190 × 140 × 10 mm. Confirm switch, ball and retaining hardware. |
| 83 | 1 | **Hold** | Fitted pocket | 85.5 mm wide, 12° tilt. Verify fit with cartridge, batteries and cable. |
| 84 | 4 | Fit | M3 shell screws | M3 × 30 in 4 mm recesses. Verify heads, nut engagement and flush ends. |
| 85 | 4 | Omit | M3 countersunk cradle screws | Replaced by C18. Do not count twice. |
| 86 | 4 | Fit | M3 nuts | Four case nuts only. Check hex pockets. |
| 87 | 4 | Fit | Non-slip feet | Place near the corners. Check stability with the cable installed. |
| 88 | 1 set | Fit | Soft cradle pads | Start with 0.5 mm front and rear pads. Verify effective depth. |
| 89 | 1 set | Fit | Mounts and retainers | PCB spacers, screws, socket brackets, button guides and control retainers. |
| 90 | 1 set | Fit | Harness finishing supplies | Strain relief, cable clips, insulating sleeves and labels. |

## C1 additions

| ID | Qty | Stage | Part | Requirement |
|---|---|---|---|---|
| C01 | 1 | **Hold** | Protected 1S 5 Ah pack | Require a written derated rating for the complete assembly. |
| C02 | 1 set | **Hold** | Keyed harness | Three-way VH candidate, shrouded header, housing and contacts. Verify crimp, wire and polarity. |
| C03 | 1 set | Carrier | Pack protection | Fuse, disconnect, reverse-polarity protection and rated conductors. |
| C04 | 1 | Bench | [BQ25630EVM](https://www.ti.com/tool/BQ25630EVM) | Test system priority and pack-absent startup with simulator. |
| C05 | 1 set | Borrow | Bench instruments | Bidirectional cell simulator, programmable load, scope, thermal probes, I²C interface. |
| C06 | 1 | Carrier | BQ25630 | Integrated CC and power path. Alternate BQ25622 needs item 60 and requalification. |
| C07 | 1 set | Carrier | Charger passives | Inductor, capacitors, TS network, CE bias, current path and test pads per reviewed design. |
| C08 | 1 | Carrier | [TPS63802](https://www.ti.com/product/TPS63802) | 3.3 V buck-boost. Verify 1.4 A plus transients. |
| C09 | 1 | Carrier | [TPS61023](https://www.ti.com/product/TPS61023) | 5 V boost. Verify 0.25 A at minimum SYS. |
| C10 | 2 sets | Carrier | Converter passives | Inductor, feedback and capacitors for each rail. Check DC bias and stability. |
| C11 | 1 | Carrier | [MAX17048](https://www.analog.com/media/en/technical-documentation/data-sheets/max17048-max17049.pdf) | Fuel gauge, bypass, alert and referenced I²C. Verify cell profile and temperature compensation. |
| C12 | 1 set | Carrier | Cutoff and wake | Comparator, latch, hysteresis and switch with hardware override. |
| C13 | 1 set | Carrier | Isolation | Reverse blocking, charge inhibit, switched peripheral feeds and bus isolation. Coordinate with 71 and 78. |
| C14 | 1 | Carrier | Momentary power switch | Wake, shutdown request and separate service disconnect. |
| C15 | Reuse | Common | Charge and fault indication | Use item 12. No extra LEDs or GPIO. |
| C16 | 1 set | **Hold** | Battery compartment | Insulation, retention, load bridge, cable restraint and service access. |
| C17 | 1 set | Carrier | USB-only expansion | Independent 3.3 V regulator, USB-valid gating, fault latches, isolation and current budget monitor. Coordinate with 75–79. |
| C18 | 4 + 4 | **Hold** | Bridge and pocket fasteners | M2.5 × 10 flat heads for bridge and M3 × 8 from below for pocket. Verify pilots and pullout. |
