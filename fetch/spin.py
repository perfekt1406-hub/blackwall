#!/usr/bin/env python3
"""The spinning logo as an animation that kitty plays by itself, also while you type.

spin.py FILE     needs fetch (this folder's PKGBUILD), ImageMagick and Iosevka Nerd Font
Records one full turn of fetch, draws every frame as a picture and writes kitty's own commands for it into FILE.
Showing it is printing the file; fetch.zsh lets fastfetch do that beside its lines.
"""
import base64, fcntl, math, os, pty, re, struct, subprocess, sys, termios, zlib
from concurrent.futures import ThreadPoolExecutor

COLS, ROWS, FRAMES, MS = 34, 19, 72, 66          # size in characters, pictures in one turn, time for each
CW, CH, COLOR = 8, 20, "#d2d2d2"                 # one character in pixels, as in bin/kitty.conf
STEP = 0.06                                      # what fetch turns per frame at speed 1


def record():
    pid, fd = pty.fork()
    if pid == 0:
        os.environ["TERM"] = "xterm-kitty"
        os.execvp("fetch", ["fetch", "--no-info", "--no-color", "--rotate-y", "--height", str(ROWS), "--size", "1.55", "--speed", str(2 * math.pi / FRAMES / STEP), "--frames", str(FRAMES + 1)])
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", ROWS + 2, COLS + 2, 0, 0))
    out = b""
    try:
        while chunk := os.read(fd, 65536):
            out += chunk
    except OSError:
        pass
    os.waitpid(pid, 0)
    return out.decode()


def frames(text):
    """What is on the screen each time fetch goes back to the top."""
    shots, screen, x, y = [], {}, 0, 0
    for m in re.finditer(r"\x1b\[([?\d;]*)([A-Za-z])|\x1b[()][A-Z0-9]|\x1b.|(\r)|(\n)|([^\x1b\r\n])", text):
        arg, cmd, cr, nl, ch = m.groups()
        if cmd == "H":
            if screen:
                shots.append(dict(screen))
            p = [int(v or 1) for v in (arg + ";1").split(";")[:2]] if arg else [1, 1]
            y, x = p[0] - 1, p[1] - 1
        elif cmd == "J":
            screen = {}
        elif cmd == "K":
            screen = {k: v for k, v in screen.items() if k[1] != y or k[0] < x}
        elif cmd == "A":
            y -= int(arg or 1)
        elif cmd == "B":
            y += int(arg or 1)
        elif cmd == "C":
            x += int(arg or 1)
        elif cr:
            x = 0
        elif nl:
            y, x = y + 1, 0
        elif ch:
            screen[x, y] = ch
            x += 1
    shots.append(screen)
    return shots


def picture(screen, font):
    rows = ["".join(screen.get((x, y), " ") for x in range(COLS)).rstrip() for y in range(ROWS)]
    text = " ".join(f"text 0,{y * CH + 15} \x27{row}\x27" for y, row in enumerate(rows) if row)
    return subprocess.run(["magick", "-size", f"{COLS * CW}x{ROWS * CH}", "xc:none", "-font", font, "-pointsize", "16", "-fill", COLOR, "-draw", text, "-depth", "8", "rgba:-"], check=True, capture_output=True).stdout


def command(keys, data=b""):
    """One graphics command; kitty takes at most 4096 characters of data at a time."""
    d = base64.standard_b64encode(data).decode()
    parts = [d[i:i + 4096] for i in range(0, len(d), 4096)] or [""]
    more = "a=f," if keys.startswith("a=f") else ""
    return "".join("\x1b_G%s;%s\x1b\\" % ((keys if i == 0 else more + "q=2") + (",m=%d" % (i < len(parts) - 1) if len(parts) > 1 else ""), p) for i, p in enumerate(parts))


if __name__ == "__main__":
    font = subprocess.run(["fc-match", "-f", "%{file}", "Iosevka Nerd Font Mono:style=Regular"], check=True, capture_output=True, text=True).stdout
    shots = frames(record())[:FRAMES]
    used = [k for s in shots for k, ch in s.items() if ch != " "]
    left, top = min(x for x, y in used), min(y for x, y in used)
    wide, high = max(x for x, y in used) - left + 1, max(y for x, y in used) - top + 1
    shots = [{(x - left, y - top): ch for (x, y), ch in s.items()} for s in shots]
    if len(shots) < FRAMES or wide > COLS or high > ROWS:
        sys.exit(f"{len(shots)} pictures, the logo is {wide} x {high} characters: does not fit")
    size = f"f=32,o=z,s={COLS * CW},v={ROWS * CH},I=1,q=2"
    out = ""
    with ThreadPoolExecutor(4) as pool:
        pictures = list(pool.map(lambda s: picture(s, font), shots))
    for i, p in enumerate(pictures):
        data = zlib.compress(p, 9)
        out += command(f"a=T,{size},c={COLS},r={ROWS},C=1", data) if i == 0 else command(f"a=f,{size},X=1,z={MS}", data)
    # the first picture's time, then: play without end
    out += command(f"a=a,I=1,q=2,r=1,z={MS}") + command("a=a,I=1,q=2,s=3,v=1")
    with open(sys.argv[1], "w") as f:
        f.write(out)
    print(f"{len(shots)} pictures, {len(out) // 1024} KB, the logo is {wide} x {high} characters in {COLS} x {ROWS}")
