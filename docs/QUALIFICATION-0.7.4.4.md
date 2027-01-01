# TanuX 0.7.4.4 qualification

January 1, 2027. The Game Boy Color edition is alpha. The PC edition
remains experimental at P4f3. These tests used emulators. They provide
no new physical validation for either system.

## Tested revision

Commit `e94e281a7c028942ca3312f0cf40d22b1384119a` includes the integration of
GBC `69e05283a5` and PC `511999ae5d` on main `3eb7996a4c`.
The tag adds the qualification record, test timings and a documentation
date correction. No executable input changed after the tests.

## PC tests

`make -C x86 clean && make -C x86 test` passed in QEMU from 11:11 to
11:33 Eastern. The 1,474,560-byte user image contains 64 packed items
(153,223 bytes). The separate test image includes 15 extra fixtures.
The kernel uses 91,768 of 131,072 reserved bytes.

- The hardware checks refused an occupied work folder. Guided tests for
  Paint, Notes and Files preserved the existing files in /home. The full
  hardware check completed on disposable media.
- Persistence checks covered older saves, a power cut, a write error,
  a full disk, write protection and disk replacement.
- The mailbox demo received reply 43 and peer status 7. The full parity
  sweep, including independent process fixtures, remains open.
- A separate QEMU check on PC 66 confirmed that the fallback kernel shell
  drops an eighth argument to `run echo` and reports success. The shell
  recovered. See the limit in the release notes.

## Game Boy tests

**151 of 151 passed** in 48.2 recorded minutes.
The [full report](benchmarks/full-0.7.4.4.json) lists every module.
The run covered both cartridge profiles and the layout stamp check.

```sh
python -m tools.rebuild_factory --sdcc "$SDCC"
python -m tools.test_profiles full --sdcc "$SDCC" --prepare --progress progress.json --logs logs --record full-0.7.4.4.json
```

Four emulator captures changed during testing. They were archived outside
the release. The tracked historical screenshots match the previous main.

## Independent rebuild

A separate clean checkout of the tested revision rebuilt the programs,
ROMs, saves and PC image. The build ran `tools.rebuild_factory`,
`build.py`, both `tools.make_demo_save` modes, `tools.qualify --build`,
`tools.verify_reference`, and a clean `make -C x86 image`.
All 82 files matched byte for byte, including 70 program and hook files,
two ROMs, four saves, four Game Boy metadata files, the PC image and
its manifest.

## SHA-256

```text
0b4321ec9aac9d1a03df45e06a24af83909e9d08ccc67d5ec8e97ee2c4ffba96 dist/gbunix-0.7.4.4.gbc
754d8fd1bbbcca3c124a62d43e74d36b46747022deabcae7388fd4e0dd142098 dist/gbunix-0.7.4.4-32k.gbc
5a23026180ded5c7310cd730cdf9326a822a576b5004ce3d07acf0e7f7786ec2 dist/gbunix-0.7.4.4-demo.sav
5a23026180ded5c7310cd730cdf9326a822a576b5004ce3d07acf0e7f7786ec2 dist/gbunix-0.7.4.4-full.sav
9fed644d457492e2f2cbfee8207021d6d49873bfdfece752c79d2d17a7009237 dist/gbunix-0.7.4.4-qa-128k.sav
3ae8bb78f284921b3c3bd2607276806711d095abc429327da953292ffcb21d46 dist/gbunix-0.7.4.4-qa-32k.sav
8b8cd11d4066add0f1f133e20754ad545a3f10dd1247ae62f61848d391094767 x86/build/gbunix.img
```

Use `gbunix-0.7.4.4-SHA256SUMS.txt` to verify the published assets.
