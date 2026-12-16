#!/usr/bin/env python3
"""Tests for the automatic fitting of logo-convert: empty borders and tall photos.
Usage: fitting.py FIXTURE_DIR SQUARE_PHOTO   (called by test.sh)
Prints PASS/FAIL lines; exit status 1 if anything failed. Never touches real logos."""
import importlib.machinery
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

m = importlib.machinery.SourceFileLoader(
    "lc", os.path.expanduser("~/.local/lib/living-ascii/logo-convert")).load_module()
fix, square = sys.argv[1], sys.argv[2]
vis = lambda l: re.sub(r"\x1b\[[0-9;]*m", "", l)
fails = 0


def check(cond, text):
    global fails
    print(("PASS  " if cond else "FAIL  ") + text)
    fails += not cond


def make(name, source, vf=None):
    cmd = ["ffmpeg", "-loglevel", "error", "-y", "-f", "lavfi", "-i", source]
    if vf:
        cmd += ["-vf", vf]
    subprocess.run(cmd + ["-frames:v", "1", f"{fix}/{name}"], check=True)
    return f"{fix}/{name}"


bands = make("bands.jpg", "testsrc2=size=600x360", "pad=600:600:0:120:black")       # fits, black bands
tallbox = make("tallbox.jpg", "testsrc2=size=300x1200", "pad=700:1400:200:100:black")  # too tall, black frame
pole = make("pole.jpg", "testsrc2=size=400x1400")                                  # too tall, no border
black = make("black.jpg", "color=black:size=400x400")                              # nothing in it

# 1. a photo without empty borders that fits: exactly the same logo as before
raw, w, h = m.decode(square)
before, _ = m.render(raw, w, (0, 0, w, h), 80)
check(m.convert(square) == before, "normal photo: logo identical to the plain 80-column conversion")

# 2. fits, with black bands: only the empty rows go, the other rows stay identical
raw, w, h = m.decode(bands)
full, _ = m.render(raw, w, (0, 0, w, h), 80)
lines, cols, rows, t, n = m.plan(bands)
start = full.index(lines[0]) if lines[0] in full else -1
check(t and not n and cols == 80 and rows < len(full) and full[start:start + rows] == lines,
      f"black bands: {len(full)} -> {rows} rows, width 80 kept, other rows unchanged")
check(bool(vis(lines[0]).strip() and vis(lines[-1]).strip()), "black bands: first and last rows are not empty")

# 3. too tall with a black frame: frame cropped, fits in MAX_ROWS
lines, cols, rows, t, n = m.plan(tallbox)
check(t and n and rows <= m.MAX_ROWS and cols < 80, f"tall photo in a black frame: cropped and narrowed to {cols}x{rows}")
inner = [vis(l) for l in lines]
check(min(len(l) - len(l.lstrip()) for l in inner if l.strip()) <= 1 and bool(inner[0].strip() and inner[-1].strip()),
      "tall photo in a black frame: no empty border left")

# 4. too tall, no border: narrowed, proportions kept
lines, cols, rows, t, n = m.plan(pole)
check(n and not t and rows <= m.MAX_ROWS and abs(cols * 1400 / 400 / 2 - rows) <= 1,
      f"tall photo: narrowed to {cols}x{rows}, proportions kept")

# 5. completely black photo: nothing to crop, no crash
lines, cols, rows, t, n = m.plan(black)
check(not t and cols == 80, "all-black photo: left as it is")

# 5b. a thin strip cut off from the subject (a phone's home bar) is not content;
#     a piece at the side, or a thick one, is kept
def box150(path):
    raw, w, h = m.decode(path)
    _, ink = m.render(raw, w, (0, 0, w, h), 150)
    return m.content_box(ink), len(ink)
bar = make("bar.jpg", "testsrc2=size=600x600", "pad=600:1000:0:0:black,drawbox=x=250:y=985:w=100:h=6:color=white:t=fill")
box, rows = box150(bar)
check(box is not None and box[3] <= round(rows * 0.6) + 1, f"thin bar below the subject: not content (crop ends at row {box and box[3]} of {rows})")
side = make("side.jpg", "testsrc2=size=500x500", "pad=800:500:0:0:black,drawbox=x=760:y=100:w=30:h=300:color=white:t=fill")
box, rows = box150(side)
check(box is not None and box[2] >= 145, "piece at the side of the subject: kept")
thick = make("thick.jpg", "testsrc2=size=600x600", "pad=600:1000:0:0:black,drawbox=x=280:y=860:w=40:h=130:color=white:t=fill")
box, rows = box150(thick)
check(box is not None and box[3] >= rows - 2, "thick piece below the subject: kept")

# 6. max_rows from the settings file
saved = (m.MAX_ROWS, m.CONF)
with tempfile.NamedTemporaryFile("w", suffix=".conf", delete=False) as f:
    f.write("# test\nmax_rows = 30\ntrim = yes\n")
m.CONF = f.name
m.load_settings()
lines, cols, rows, t, n = m.plan(pole)
check(m.MAX_ROWS == 30 and rows <= 30, f"max_rows = 30 in the settings file -> {cols}x{rows}")
lines, cols, rows, t, n = m.plan(square)
check(rows <= 30 and n, f"max_rows = 30 also narrows a 40-row square photo -> {cols}x{rows}")
os.unlink(f.name)
m.MAX_ROWS, m.CONF = saved

# 7. --refit, in a separate folder (the real logos are not touched)
d = tempfile.mkdtemp()
m.OUT_DIR, m.DONE_DIR, m.BACKUP_DIR = f"{d}/logos", f"{d}/done", f"{d}/backup"
os.makedirs(m.OUT_DIR)
os.makedirs(m.DONE_DIR)


def put(name, lines, photo=None, age=3600):
    p = f"{m.OUT_DIR}/{name}.txt"
    with open(p, "w") as f:
        f.write("\n".join(lines) + "\n")
    t0 = time.time() - age
    os.utime(p, (t0, t0))
    if photo:
        shutil.copy(photo, f"{m.DONE_DIR}/{name}.jpg")


raw, w, h = m.decode(pole)
tall80, _ = m.render(raw, w, (0, 0, w, h), 80)
put("good", before, square)
put("tall", tall80, pole)
put("band", ["", "", "", "", ""] + before[:20] + ["", "", ""])     # like a website logo: no photo
put("lonely", tall80)                                               # too tall, photo missing
names = ("good", "tall", "band", "lonely")
snap = {k: open(f"{m.OUT_DIR}/{k}.txt").read() for k in names}
times = {k: os.stat(f"{m.OUT_DIR}/{k}.txt").st_mtime for k in names}
m.refit(dry_run=True)
check(all(open(f"{m.OUT_DIR}/{k}.txt").read() == snap[k] for k in names), "--refit --dry-run changes nothing")
m.refit(dry_run=False)
after = {k: open(f"{m.OUT_DIR}/{k}.txt").read().rstrip("\n").split("\n") for k in names}
check(open(f"{m.OUT_DIR}/good.txt").read() == snap["good"], "--refit leaves a logo that is fine byte for byte")
check(len(after["tall"]) <= m.MAX_ROWS, f"--refit redraws a too-tall logo from its photo ({len(tall80)} -> {len(after['tall'])} rows)")
check(after["band"] == before[:20], "--refit removes empty rows of a logo without a photo, the rest identical")
check(len(after["lonely"]) == len(tall80), "--refit leaves a too-tall logo alone when its photo is missing")
check(all(abs(os.stat(f"{m.OUT_DIR}/{k}.txt").st_mtime - times[k]) < 1 for k in names), "--refit keeps each logo's 'added' time")
# keep list: a too-tall logo named in "keep" is never refitted
put("kept", tall80, pole)
with tempfile.NamedTemporaryFile("w", suffix=".conf", delete=False) as f:
    f.write("keep = Other, kept\n")
saved_conf = m.CONF
m.CONF = f.name
m.load_settings()
m.refit(dry_run=False)
check(open(f"{m.OUT_DIR}/kept.txt").read().rstrip("\n").split("\n") == tall80, "--refit never changes a logo in the keep list")
os.unlink(f.name)
m.CONF, m.KEEP = saved_conf, set()
bk = sorted(f for _, _, fs in os.walk(m.BACKUP_DIR) for f in fs)
check(bk == ["band.txt", "tall.txt"], f"--refit saved the old versions it replaced: {bk}")
shutil.rmtree(d)
sys.exit(1 if fails else 0)
