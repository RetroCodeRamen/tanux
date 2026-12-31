#!/bin/sh
# Packed inventory of the user image and the test image (C-102).
# Host part: measures the item count and bytes of both ramdisks, requires
# that packed, writable and root file IDs do not overlap, that no test-only
# fixture (tests/fixtures.list) is in the user image, that the test image
# holds the same user files plus every fixture, and that the tests which
# need fixtures boot the test image.
# QEMU part: boots a throwaway copy of the user image, compares the
# kernel's file count and ls -l /usr/bin with the host measurement, requires
# Command not found for fixtures, and runs `hwtest inventory`, also with a
# changed /motd.txt, which must stay as the user left it.
# Writes only under x86/build. No physical disk, no network.
# QEMU is not ThinkPad validation.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
BUILD="$ROOT/build"
IMG="$BUILD/gbunix.img"
COPY="$BUILD/inventory.img"
EXPECT="$BUILD/inventory-expect.txt"
SERIAL="$BUILD/inventory-serial.log"
QEMU_LOG="$BUILD/inventory-qemu.log"
MONITOR="$BUILD/inventory.mon"
QEMU=${QEMU:-qemu-system-i386}

for f in "$IMG" "$BUILD/gbunix-test.img"; do
    if [ ! -f "$f" ]; then
        echo "missing image: $f" >&2
        exit 1
    fi
done

if ! command -v "$QEMU" >/dev/null 2>&1; then
    echo "missing emulator: $QEMU" >&2
    exit 1
fi

python3 -B - "$ROOT" "$EXPECT" <<'PY'
import json, pathlib, re, struct, sys, zlib

root = pathlib.Path(sys.argv[1])
build = root / "build"
sys.path.insert(0, str(root / "tools"))
import mkimage, mkramdisk


def fail(msg):
    raise SystemExit("inventory: " + msg)


def defines(path):
    text = (root / path).read_text(encoding="utf-8")
    return {k: int(v) for k, v in
            re.findall(r"^#define\s+(\w+)\s+(\d+)u?\s*$", text, re.M)}


ns = defines("kernel/ns.c")
ov = defines("kernel/overlay.h")
rd = defines("kernel/ramdisk.h")
hw = defines("user/hwtest.c")
first, root_id = ns["NS_ID_FILE0"], ns["NS_ID_ROOT"]
cap = rd["RAMDISK_MAX_FILES"]
wbase, wcount = ov["OV_ID_BASE"], ov["OV_MAX_ENTRIES"]
fixed = {k: v for k, v in ns.items()
         if k.startswith("NS_ID_") and k not in ("NS_ID_FILE0", "NS_ID_ROOT")}
if not fixed:
    fail("no fixed directory IDs found in kernel/ns.c")
if cap != mkramdisk.MAX_FILES:
    fail("mkramdisk.py packs %d files, the kernel takes %d"
         % (mkramdisk.MAX_FILES, cap))
if (hw["ID_PACKED"], hw["ID_WRITABLE"], hw["ID_ROOT"]) != (first, wbase, root_id):
    fail("the ID ranges in user/hwtest.c differ from the kernel's")


def overlap(ranges):
    """RANGES are (name, first, last). Returns a complaint or None."""
    ranges = sorted(ranges, key=lambda r: r[1])
    for (a, _, end), (b, begin, _) in zip(ranges, ranges[1:]):
        if end >= begin:
            return "%s IDs (to %d) overlap %s IDs (from %d)" % (a, end, b, begin)
    return None


def id_ranges(packed):
    return ([(k, v, v) for k, v in fixed.items()] +
            [("packed", first, first + packed - 1),
             ("writable", wbase, wbase + wcount - 1),
             ("root", root_id, root_id)])


# The check itself must notice both kinds of overlap.
if not overlap(id_ranges(wbase - first + 1)):
    fail("an overlap of packed and writable IDs went unnoticed")
if not overlap([("writable", wbase, root_id), ("root", root_id, root_id)]):
    fail("an overlap of writable and root IDs went unnoticed")
problem = overlap(id_ranges(cap))
if problem:
    fail("at the %d-file cap: %s" % (cap, problem))

lay = mkimage.read_layout(build / "layout.sh")
at = lay["RAMDISK_LBA"] * 512
room = lay["RAMDISK_SECTORS"] * 512


def unpack(image_name, ramdisk_name):
    image = (build / image_name).read_bytes()
    if len(image) != 1474560:
        fail("%s has %d bytes" % (image_name, len(image)))
    data = (build / ramdisk_name).read_bytes()
    if image[at:at + len(data)] != data or any(image[at + len(data):at + room]):
        fail("%s does not hold %s" % (image_name, ramdisk_name))
    magic, version, count, diroff, size = struct.unpack_from("<IHHII", data)
    if magic != mkramdisk.MAGIC or version != mkramdisk.VERSION or diroff != 32:
        fail("%s is not a TRD1 ramdisk" % ramdisk_name)
    if not 0 < count <= cap or not 32 + 32 * count <= size <= len(data):
        fail("%s: %d items in %d bytes" % (ramdisk_name, count, size))
    files, end = {}, 32 + 32 * count
    for i in range(count):
        name, off, length, crc, _ = struct.unpack_from("<16sIIII", data, 32 + 32 * i)
        name = name.rstrip(b"\0").decode("ascii")
        body = data[off:off + length]
        if off != end or off + length > size or name in files:
            fail("%s: bad entry %s" % (ramdisk_name, name))
        if zlib.crc32(body) & 0xFFFFFFFF != crc:
            fail("%s: bad CRC of %s" % (ramdisk_name, name))
        files[name] = body
        end = off + length
    if end != size:
        fail("%s: %d stray bytes" % (ramdisk_name, size - end))
    problem = overlap(id_ranges(count))
    if problem:
        fail("%s: %s" % (ramdisk_name, problem))
    return image, files, {
        "image": image_name, "items": count, "items_max": cap,
        "bytes": size, "bytes_padded": len(data), "bytes_max": room,
        "content_bytes": sum(len(b) for b in files.values()),
        "packed_ids": [first, first + count - 1],
        "files": {n: len(b) for n, b in files.items()}}


user_img, user, user_m = unpack("gbunix.img", "ramdisk.img")
test_img, test, test_m = unpack("gbunix-test.img", "ramdisk-test.img")
if user_img[:at] != test_img[:at] or user_img[at + room:] != test_img[at + room:]:
    fail("the two images differ outside the ramdisk")

fixtures = mkramdisk.read_list(root / "tests" / "fixtures.list")
if not fixtures:
    fail("tests/fixtures.list is empty")
leaked = sorted(fixtures & set(user))
if leaked:
    fail("test fixtures in the user image: " + " ".join(leaked))
if set(test) != set(user) | fixtures:
    fail("the test image is not the user files plus the fixtures: %s"
         % " ".join(sorted(set(test) ^ (set(user) | fixtures))))
for name, body in user.items():
    if test[name] != body:
        fail("%s differs between the two images" % name)

# Placement of kernel/ns.c: is_root_factory, is_etc_conf, BOOT_FILE.
elsewhere = {"README.TXT", "motd.txt", "MANUAL.TXT", "input.conf",
             "screen.conf", "store.conf", "version"}
programs = [n for n in user if n not in elsewhere]
for name in programs:
    if user[name][:5] != b"GBX\x01\x86":
        fail("/usr/bin/%s in the user image is not a PC program" % name)
    if len(name) > 11:
        fail("/usr/bin/%s is longer than 11 characters" % name)

# Coverage: every test that needs a fixture, or the listing that has them,
# boots the test image, and its make target builds that image.
makefile = (root / "Makefile").read_text(encoding="utf-8")
for script in ("loader", "spawn", "textapps", "writefs", "scrollback",
               "pager", "sched", "jobs", "persist", "console"):
    text = (root / "tests" / (script + ".sh")).read_text(encoding="utf-8")
    if "gbunix-test.img" not in text or "gbunix.img" in text:
        fail("tests/%s.sh does not boot the test image" % script)
    if not re.search(r"^%s-test: test-image\n\tsh \$\(ROOT\)/tests/%s\.sh$"
                     % (script, script), makefile, re.M):
        fail("%s-test does not depend on test-image" % script)

report = {"user": user_m, "test": test_m, "fixtures": sorted(fixtures),
          "fixed_ids": sorted(fixed.values()),
          "packed_ids_max": [first, first + cap - 1],
          "writable_ids": [wbase, wbase + wcount - 1], "root_id": root_id}
(build / "INVENTORY.json").write_text(json.dumps(report, indent=2) + "\n")
for label, m in (("user image", user_m), ("test image", test_m)):
    print("MEASURE: %s: %d of %d packed items, %d bytes (%d padded) of %d, "
          "IDs %d-%d" % (label, m["items"], cap, m["bytes"],
                         m["bytes_padded"], room, *m["packed_ids"]))
print("MEASURE: %d test fixtures, %d bytes"
      % (len(fixtures), sum(len(test[n]) for n in fixtures)))
print("PASS: packed IDs %d-%d at most, writable IDs %d-%d and root ID %d "
      "do not overlap" % (first, first + cap - 1, wbase, wbase + wcount - 1,
                          root_id))
print("PASS: no test fixture in the user image; all are in the test image")
pathlib.Path(sys.argv[2]).write_text(
    "%d\n" % len(user) + "".join(n + "\n" for n in programs))
PY

rm -f "$SERIAL" "$QEMU_LOG" "$MONITOR" "$COPY"
cp "$IMG" "$COPY"

qpid=""
cleanup() {
    if [ -n "${qpid:-}" ] && kill -0 "$qpid" 2>/dev/null; then
        kill "$qpid" 2>/dev/null || true
        wait "$qpid" 2>/dev/null || true
    fi
    rm -f "$MONITOR" "$COPY"
}
trap cleanup EXIT

set +e
timeout -k 2 120 "$QEMU" \
    -machine pc \
    -cpu pentium \
    -m 32 \
    -drive file="$COPY",format=raw,if=floppy \
    -boot a \
    -display none \
    -serial file:"$SERIAL" \
    -monitor unix:"$MONITOR",server,nowait \
    -no-reboot \
    >"$QEMU_LOG" 2>&1 &
qpid=$!
set -e

set +e
python3 - "$MONITOR" "$SERIAL" "$EXPECT" "$ROOT/rootfs/motd.txt" <<'PY'
import socket, sys, time

monitor, serial, expect_path, motd_path = sys.argv[1:5]
PROMPT = "/home> "
NAMED = {" ": "spc", "/": "slash", ".": "dot", "-": "minus", ">": "shift-dot"}
with open(expect_path, encoding="ascii") as fh:
    count, *programs = fh.read().split()
with open(motd_path, encoding="ascii", newline="") as fh:
    motd = fh.read()

def serial_text():
    try:
        with open(serial, "r", encoding="utf-8", errors="replace") as fh:
            return fh.read().replace("\r", "")
    except FileNotFoundError:
        return ""

def wait_from(start, needle, timeout):
    """Wait for NEEDLE after offset START; return the offset past it."""
    deadline = time.time() + timeout
    while time.time() < deadline:
        at = serial_text().find(needle, start)
        if at >= 0:
            return at + len(needle)
        time.sleep(0.05)
    raise SystemExit("missing %r after:\n%s" % (needle, serial_text()[start:][-1500:]))

def connect_monitor(timeout):
    deadline = time.time() + timeout
    last_err = None
    while time.time() < deadline:
        sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        try:
            sock.connect(monitor)
            sock.settimeout(2.0)
            try:
                sock.recv(4096)
            except socket.timeout:
                pass
            return sock
        except OSError as err:
            last_err = err
            sock.close()
            time.sleep(0.05)
    raise SystemExit("monitor socket not ready: %s" % last_err)

def sendkey(key):
    sock.sendall(("sendkey %s 30\n" % key).encode("ascii"))
    time.sleep(0.08)

def run_line(text, timeout=8.0):
    start = len(serial_text())
    for ch in text:
        sendkey(NAMED.get(ch, ch))
    sendkey("ret")
    start = wait_from(start, "\n> " + text + "\n", 6.0)
    end = wait_from(start, PROMPT, timeout) - len(PROMPT)
    return serial_text()[start:end]

def expect(text, want, timeout=8.0):
    got = run_line(text, timeout)
    if got != want:
        raise SystemExit("%r printed %r, not %r" % (text, got[-600:], want))

def self_test():
    expect("hwtest inventory", "PASS  Ramdisk\nPASS  Restore\n", 30.0)
    expect("status", "0\n")
    expect("ls -l /home", "")

wait_from(0, "TanuX splash: waiting for key", 8.0)
sock = connect_monitor(4.0)
try:
    sendkey("spc")
    at = wait_from(0, "G-Shell ready.", 22.0)
    wait_from(at, PROMPT, 6.0)
    if "ramdisk: files %s\n" % count not in serial_text():
        raise SystemExit("the kernel did not report %s packed files" % count)

    expect("ls -l /usr/bin", "".join(n + "\n" for n in programs), 15.0)
    for name in ("fault", "ovfill", "badhdr", "jobloop"):
        expect(name, "Command not found\n")
        expect("status", "2\n")
    expect("chello", "Hello from C!\n")
    print("PASS: /usr/bin lists the user programs and no fixture")

    self_test()
    expect("/usr/bin/cat /motd.txt", motd)
    # A file the user changed, or removed, is left alone.
    expect("echo mine > /motd.txt", "")
    self_test()
    expect("/usr/bin/cat /motd.txt", "mine\n")
    expect("rm /motd.txt", "")
    self_test()
    if "motd.txt" in run_line("ls -l /").split():
        raise SystemExit("hwtest brought back a removed /motd.txt")
    expect("restore /motd.txt", "")
    expect("/usr/bin/cat /motd.txt", motd)
    # A user's own file in /usr/bin need not be a program.
    expect("copy /motd.txt /usr/bin/own", "Copied.\n")
    expect("rm /usr/bin/true", "")
    expect("echo mine > /usr/bin/true", "")
    self_test()
    expect("/usr/bin/cat /usr/bin/true", "mine\n")
    print("PASS: hwtest inventory keeps the user's files")
finally:
    sock.close()
PY
status=$?
set -e

if [ "$status" -ne 0 ]; then
    echo "inventory session failed" >&2
    cat "$SERIAL" >&2 || true
    cat "$QEMU_LOG" >&2 || true
    exit 1
fi

for bad in "SMOKE:FAIL" "exc: fatal"; do
    if grep -F -q "$bad" "$SERIAL"; then
        echo "serial log contains: $bad" >&2
        cat "$SERIAL" >&2
        exit 1
    fi
done

echo "PASS: TanuX PC packed inventory"
