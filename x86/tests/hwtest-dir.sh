#!/bin/sh
# Focused QEMU regression for the work directory of /usr/bin/hwtest
# (C-100d). When /home/hwt.d is already a file, or a directory that this
# run did not create, hwtest must refuse with status 1, start no check,
# write no report and leave every file as it was. The sentinels /home/a
# and /home/o have the names that the first check writes.
# With /home/hwt.d absent, files already named /home/hwpaint.gfx,
# /home/hwnotes.txt or /home/hwfiles.txt must survive the matching
# guided check. The check writes only in a /home/hwt.d it created.
# Boots a throwaway copy of the image under x86/build and deletes it.
# Does not touch physical disks or the network.
# QEMU is not ThinkPad validation.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
BUILD="$ROOT/build"
IMG="$BUILD/gbunix.img"
COPY="$BUILD/hwtest-dir.img"
SERIAL="$BUILD/hwtest-dir-serial.log"
QEMU_LOG="$BUILD/hwtest-dir-qemu.log"
MONITOR="$BUILD/hwtest-dir.mon"
QEMU=${QEMU:-qemu-system-i386}

if [ ! -f "$IMG" ]; then
    echo "missing image: $IMG" >&2
    exit 1
fi

if ! command -v "$QEMU" >/dev/null 2>&1; then
    echo "missing emulator: $QEMU" >&2
    exit 1
fi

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
timeout -k 2 180 "$QEMU" \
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
python3 - "$MONITOR" "$SERIAL" <<'PY'
import socket, sys, time

monitor, serial = sys.argv[1:3]
PROMPT = "/home> "
REFUSAL = "Cannot use folder\n/home/hwt.d\n"
PAINT = "Press Enter to start Paint. In Paint press Enter to draw a dot, tap\nCtrl, then press Enter to save"
NOTES = "Press Enter to start Notes. In Notes type a word, tap Ctrl, click\nSave, then hold Ctrl and press D"
BROWSER = ("Press Enter to start Files. In /home/hwt.d click hwfiles.txt, Open,\n"
           "then Notes. Type a word, tap Ctrl, click Save, hold Ctrl and press D,\n"
           "then click Close")
NAMED = {" ": "spc", "/": "slash", ".": "dot", "-": "minus", ">": "shift-dot"}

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

def listing(folder):
    return sorted(run_line("ls -l " + folder).splitlines())

def expect_listing(folder, names):
    got = listing(folder)
    if got != sorted(names):
        raise SystemExit("%s holds %r, not %r" % (folder, got, sorted(names)))

def refused(files):
    """hwtest must refuse and change none of FILES or their folders."""
    folders = sorted({path.rsplit("/", 1)[0] for path in files})
    before = {folder: listing(folder) for folder in folders}
    expect("hwtest", REFUSAL, 15.0)
    expect("status", "1\n")
    for path, content in files.items():
        expect("/usr/bin/cat " + path, content)
    for folder in folders:
        expect_listing(folder, before[folder])

def make(files):
    for path, content in files.items():
        expect("echo %s > %s" % (content.strip(), path), "")
        expect("/usr/bin/cat " + path, content)

def click(dx, dy):
    """Move from the last place; counts are half of even canvas pixels."""
    for _ in range(6):
        sock.sendall(b"mouse_move %d %d\n" % (dx // 2, dy // 2))
        time.sleep(0.05)
    time.sleep(0.2)
    sock.sendall(b"mouse_button 1\n")
    time.sleep(0.1)
    sock.sendall(b"mouse_button 0\n")
    time.sleep(0.4)

def finish_one(cmd, prompt, work, keep, timeout_run=20.0):
    """Run one guided check to PASS; keep every sentinel as it was."""
    start = len(serial_text())
    for ch in cmd:
        sendkey(NAMED.get(ch, ch))
    sendkey("ret")
    wait_from(start, prompt + "\n", 8.0)
    sendkey("ret")
    work()
    wait_from(start, "PASS  ", timeout_run)
    wait_from(start, PROMPT, 8.0)
    expect("status", "0\n")
    for path, content in keep.items():
        expect("/usr/bin/cat " + path, content)
    names = [path.rsplit("/", 1)[1] for path in keep]
    expect_listing("/home", names)

wait_from(0, "TanuX splash: waiting for key", 8.0)
sock = connect_monitor(4.0)
try:
    sendkey("spc")
    at = wait_from(0, "G-Shell ready.", 22.0)
    wait_from(at, PROMPT, 6.0)
    expect_listing("/home", [])

    outer = {"/home/a": "keepa\n", "/home/o": "keepo\n"}
    make(outer)

    # 1. A regular file has the name of the work directory.
    clash = {"/home/hwt.d": "mine\n"}
    make(clash)
    expect_listing("/home", ["a", "hwt.d", "o"])
    refused({**outer, **clash})
    expect("rm /home/hwt.d", "")

    # 2. A directory that this run did not create keeps its files.
    expect("mkdir /home/hwt.d", "")
    inner = {"/home/hwt.d/a": "inna\n", "/home/hwt.d/o": "inno\n"}
    make(inner)
    expect_listing("/home", ["a", "hwt.d/", "o"])
    refused({**outer, **inner})

    # 3. So does an empty one: it is not removed.
    for path in inner:
        expect("rm " + path, "")
    refused(outer)
    expect_listing("/home", ["a", "hwt.d/", "o"])
    expect_listing("/home/hwt.d", [])
    expect("rmdir /home/hwt.d", "")

    # 4. Guided Paint, Notes and Files leave files of the old work names.
    keep = {
        "/home/hwpaint.gfx": "keepp\n",
        "/home/hwnotes.txt": "keepn\n",
        "/home/hwfiles.txt": "keepf\n",
    }
    make(keep)
    expect_listing("/home", ["a", "hwfiles.txt", "hwnotes.txt",
                             "hwpaint.gfx", "o"])

    def do_paint():
        time.sleep(1.5)
        for key in ("ret", "ctrl", "ret"):
            sendkey(key)
            time.sleep(0.4)

    def do_notes():
        time.sleep(1.5)
        for key in ("h", "i", "ctrl"):
            sendkey(key)
        time.sleep(1.5)
        for _ in range(3):
            sock.sendall(b"mouse_move -60 -60\n")
            time.sleep(0.1)
        sock.sendall(b"mouse_button 1\n")
        time.sleep(0.1)
        sock.sendall(b"mouse_button 0\n")
        time.sleep(1.5)
        sendkey("ctrl-d")

    def do_files():
        time.sleep(1.5)
        click(-60, -36)  # hwfiles.txt (20, 36) from the centre
        click(20, 88)    # Open
        time.sleep(1.5)
        click(-40, 44)   # Notes
        time.sleep(1.5)
        for key in ("h", "i", "ctrl"):
            sendkey(key)
        time.sleep(1.5)
        click(-60, -60)  # Save
        time.sleep(1.5)
        sendkey("ctrl-d")
        time.sleep(1.5)
        click(60, -68)   # Close

    finish_one("hwtest paint", PAINT, do_paint, {**outer, **keep})
    finish_one("hwtest notes", NOTES, do_notes, {**outer, **keep})
    finish_one("hwtest files", BROWSER, do_files, {**outer, **keep})
finally:
    sock.close()
print("PASS: hwtest refuses a taken /home/hwt.d and keeps every file")
PY
status=$?
set -e

if [ "$status" -ne 0 ]; then
    echo "hwtest work directory session failed" >&2
    cat "$SERIAL" >&2 || true
    cat "$QEMU_LOG" >&2 || true
    exit 1
fi

for bad in "SMOKE:FAIL" "exc: fatal" "TanuX PC HW TEST"; do
    if grep -F -q "$bad" "$SERIAL"; then
        echo "serial log contains: $bad" >&2
        cat "$SERIAL" >&2
        exit 1
    fi
done

echo "PASS: TanuX PC hwtest work directory"
