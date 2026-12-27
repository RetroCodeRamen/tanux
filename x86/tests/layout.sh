#!/bin/sh
# Host check of the disk and memory layout (x86/layout.mk): every part is at
# its place in the image, the save area is empty, and tools/mkimage.py refuses
# a kernel with less than 4 KiB free, overlapping areas and too large parts.
# Boots nothing and writes only under x86/build.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)

python3 -B - "$ROOT" <<'PY'
import pathlib, shutil, subprocess, sys, tempfile

root = pathlib.Path(sys.argv[1])
build = root / "build"
tool = str(root / "tools" / "mkimage.py")
sys.path.insert(0, str(root / "tools"))
import mkimage

lay = mkimage.read_layout(build / "layout.sh")
image = (build / "gbunix.img").read_bytes()
if len(image) != 1474560:
    raise SystemExit("layout: the image has %d bytes" % len(image))
for name, place in mkimage.PARTS:
    data = (build / name).read_bytes()
    at = lay[place + "_LBA"] * 512
    if image[at:at + len(data)] != data:
        raise SystemExit("layout: %s is not at LBA %d" % (name, at // 512))
if any(image[lay["POWER_FLAG_LBA"] * 512:][:512]):
    raise SystemExit("layout: the power flag is set in the built image")
if any(image[lay["SAVE_FLAG_LBA"] * 512:]):
    raise SystemExit("layout: the save area of the built image is not empty")
print("PASS: every part is at its place; the save area is empty")


def run(args, text=""):
    done = subprocess.run([sys.executable, "-B", tool] + [str(a) for a in args],
                          input=text, capture_output=True, text=True)
    return done.returncode, done.stdout + done.stderr


def expect(what, result, ok, needle):
    code, out = result
    if (code == 0) != ok or needle not in out:
        raise SystemExit("layout: %s: exit %d, %r" % (what, code, out))


with tempfile.TemporaryDirectory(dir=build) as tmp:
    tmp = pathlib.Path(tmp)
    fake = tmp / "kernel.bin"

    def kernel(disk_free, memory_free):
        fake.write_bytes(bytes(lay["KERNEL_SECTORS"] * 512 - disk_free))
        end = lay["RAMDISK_LOAD_PHYS"] - memory_free
        return run(["kernel", build / "layout.sh", fake],
                   "  9: %08x  0 NOTYPE GLOBAL DEFAULT 4 _kernel_end\n" % end)

    expect("4 KiB free", kernel(4096, 4096), True, "(4096 B free)")
    expect("disk window full", kernel(4095, 9999), False, "only 4095 B free")
    expect("memory full", kernel(9999, 4095), False, "only 4095 B free")
    print("PASS: less than 4 KiB for the kernel stops the build")

    for name, _ in mkimage.PARTS:
        shutil.copyfile(build / name, tmp / name)
    shutil.copyfile(build / "boot.bin", tmp / "boot.bin")

    def changed(**values):
        new = dict(lay, **values)
        (tmp / "layout.sh").write_text(
            "".join("%s=%d\n" % item for item in new.items()))
        return run(["image", tmp / "layout.sh", tmp, tmp / "out.img"])

    expect("same layout", changed(), True, "sectors")
    if (tmp / "out.img").read_bytes() != image:
        raise SystemExit("layout: the same parts gave another image")
    expect("disk overlap", changed(RAMDISK_LBA=lay["RAMDISK_LBA"] - 1), False,
           "KERNEL overlaps RAMDISK")
    expect("save overlap", changed(SAVE_FLAG_LBA=lay["RAMDISK_LBA"] + 8),
           False, "RAMDISK overlaps save flag")
    expect("memory overlap", changed(KERNEL_PHYS=lay["STAGE2_PHYS"]), False,
           "overlaps")
    cyl = lay["CYLINDER_SECTORS"]
    expect("copy past the disk",
           changed(SAVE_SLOT_SECTORS=lay["SAVE_SLOT_SECTORS"] + cyl),
           False, "copy 1 overlaps end of disk")
    # 27 cylinders, 486 KiB: the flag and two copies of 13.
    flag = lay["DISK_SECTORS"] - 27 * cyl
    expect("small save area",
           changed(SAVE_FLAG_LBA=flag, SAVE_SLOT0_LBA=flag + cyl,
                   SAVE_SLOT_SECTORS=13 * cyl),
           False, "less than 512 KiB for saved files")
    (tmp / "splash.bin").write_bytes(bytes(lay["SPLASH_SECTORS"] * 512 + 1))
    expect("large part", changed(), False, "splash.bin has")
print("PASS: overlapping areas and too large parts are refused")
PY
