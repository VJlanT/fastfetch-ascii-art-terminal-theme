#!/usr/bin/env python3
"""Tests for `wall`, without touching the real desktop: the Plasma calls are replaced
by a recorder, and pictures and state live in a temporary folder. Called by test.sh."""
import importlib.machinery
import io
import os
import shutil
import sys
import tempfile
import time
from contextlib import redirect_stdout

os.environ.pop("__logo_current", None)    # the terminal running the tests has its own logo
w = importlib.machinery.SourceFileLoader("wall", os.path.expanduser("~/.local/bin/wall")).load_module()
d = tempfile.mkdtemp()
w.PICS, w.STATE_DIR = f"{d}/pics", f"{d}/state"
w.STATE = f"{d}/state/state.json"
w.SHELL_LOGO = f"{d}/shell-logo"
os.makedirs(w.PICS)
names = ["Alpha", "Beta", "Gamma", "SmokinA", "SmokinB"]
for n in names:
    open(f"{w.PICS}/{n}.png", "w").close()
shown, desktop = [], {"saved": [{"screen": 0, "plugin": "org.kde.slideshow", "conf": {"SlideInterval": 300}}]}
w.show = lambda name: shown.append(name)
w.read_wallpaper = lambda: desktop["saved"]
w.write_wallpaper = lambda saved: desktop.__setitem__("restored", saved)
fails = 0


def check(cond, text):
    global fails
    print(("PASS  " if cond else "FAIL  ") + text)
    fails += not cond


def run(*args):
    sys.argv = ["wall", *args]
    out = io.StringIO()
    code = 0
    try:
        with redirect_stdout(out):
            w.main()
    except SystemExit as e:
        code = e.code if isinstance(e.code, int) else (1 if e.code else 0)
        if isinstance(e.code, str):
            out.write(e.code)
    return code, out.getvalue().strip()


code, out = run("next")
check(code != 0 and "off" in out, "wall: commands refuse to run while the slideshow is off")
run("on", "10m")
st = w.load()
check(st["on"] and st["every"] == 600 and shown and st["current"] == shown[-1], "wall on 10m: starts, shows a picture")
check(st["saved"] == desktop["saved"], "wall on: the previous wallpaper is saved")
seen = {st["current"]}
for _ in range(len(names) - 1):
    run("next")
    seen.add(w.load()["current"])
check(seen == set(names), "wall next (random): every picture once before any repeats")
before = w.load()["current"]
run("next")
after = w.load()["current"]
run("prev")
check(w.load()["current"] == before, "wall prev: goes back to the picture before")
run("next")
check(w.load()["current"] == after, "wall next after prev: returns to where it was")
check(run("set", "gam")[1] == "Gamma" and shown[-1] == "Gamma", "wall set: part of the name is enough")
code, out = run("set", "smokin")
check(code != 0 and "SmokinA" in out and "SmokinB" in out, "wall set: an ambiguous name lists the matches")
check(run("set", "zzz")[0] != 0, "wall set: unknown name is refused")
run("order", "name")
run("set", "Alpha")
run("next")
check(w.load()["current"] == "Beta", "wall order name: alphabetical")
run("order", "random")
check(run("every", "2h")[0] == 0 and w.load()["every"] == 7200, "wall every 2h")
check(run("every", "10s")[0] != 0 and run("every", "soon")[0] != 0, "wall every: under 1m or nonsense refused")
run("pause")
st = w.load()
st["changed"] -= 10 ** 6
w.save(st)
n = len(shown)
run("tick")
check(len(shown) == n, "wall pause: the timer does not change the picture")
run("resume")
st = w.load()
st["changed"] = time.time() - 7200
w.save(st)
run("tick")
check(len(shown) == n + 1, "wall tick: changes the picture once the interval has passed")
n = len(shown)
run("tick")
check(len(shown) == n, "wall tick: does nothing before the interval has passed")
os.remove(f"{w.PICS}/{w.load()['current']}.png")
run("tick")
check(len(shown) == n + 1 and os.path.exists(f"{w.PICS}/{w.load()['current']}.png"),
      "wall tick: a removed picture is replaced right away")
open(w.SHELL_LOGO, "w").write("/x/logos/Beta.txt\n")
run("shell")
check(w.load()["current"] == "Beta", "wall shell: shows the terminal's logo")
check("* Beta" in run("list")[1], "wall list marks the picture on screen")
run("off")
check(not w.load()["on"] and desktop.get("restored") == desktop["saved"], "wall off: puts the saved wallpaper back")
n = len(shown)
run("tick")
check(len(shown) == n, "wall off: the timer leaves the desktop alone")

# living wallpaper: `show` hands the picture to the plugin instead of the image plugin
real_show = importlib.machinery.SourceFileLoader("wall2", os.path.expanduser("~/.local/bin/wall")).load_module().show
scripts = []
w.plasma = lambda script: scripts.append(script) or ""
w.LIVE_DIR = f"{d}/live"
os.makedirs(w.LIVE_DIR)
open(f"{w.LIVE_DIR}/Gamma.json", "w").write('{"v": 2, "name": "Gamma", "photo": "file:///x/Gamma.jpg"}')
w.LIVE_PATHS = [d]                                   # "installed"
for n in names:                                      # the tick test removed one
    open(f"{w.PICS}/{n}.png", "w").close()
run("live", "on")
st = w.load()
check(st["live"] and st["on"], "wall live on: living mode, slideshow started")
w.show = lambda name: (shown.append(name), real_show.__globals__.update(
    load=w.load, plasma=w.plasma, LIVE_DIR=w.LIVE_DIR, PICS=w.PICS), real_show(name))
scripts.clear()
run("set", "Gamma")
check(scripts and "fastfetch.livingascii" in scripts[-1] and "Gamma.jpg" in scripts[-1] and "org.kde.image" not in scripts[-1],
      "wall set (live): the picture goes to the Living ASCII plugin, with its photo")
scripts.clear()
run("set", "Alpha")
ok = scripts and '\\"png\\"' in scripts[-1] and "Alpha.png" in scripts[-1] and '\\"photo\\"' not in scripts[-1]
if not ok:
    print("      got:", scripts[-1] if scripts else "nothing")
check(ok,
      "wall set (live): a picture without live data falls back to its PNG")
scripts.clear()
run("live", "off")
check(not w.load()["live"] and scripts and "org.kde.image" in scripts[-1], "wall live off: back to the still picture")
w.LIVE_PATHS = [f"{d}/nowhere"]
code, out = run("live", "on")
check(code != 0 and "not installed" in out and not w.load()["live"], "wall live on: refused when the plugin is missing")

# wall fx: settings of the living wallpaper
import re as _re
scripts.clear()
check(run("fx", "transition", "fo")[0] == 0 and 'writeConfig("Transition", "focus")' in scripts[-1], "wall fx: a choice by its first letters")
check(run("fx", "speed", "9")[0] == 0 and 'writeConfig("Speed", 3' in scripts[-1], "wall fx: a number is kept inside its range")
check(run("fx", "cycle-source", "sunset")[0] == 0 and run("fx", "Breathe", "on")[0] == 0 and 'writeConfig("Breathe", true)' in scripts[-1],
      "wall fx: names as typed (cycle-source, Breathe)")
n = len(scripts)
check(run("fx", "colour-mode", "neon")[0] != 0 and run("fx", "custom1", "pink")[0] != 0 and run("fx", "nothing", "1")[0] != 0
      and len(scripts) == n, "wall fx: wrong values and names are refused, nothing written")
check(run("fx", "custom2", "#00FF88")[0] == 0 and 'writeConfig("Custom2", "#00ff88")' in scripts[-1], "wall fx: colours as #rrggbb")
code, out = run("fx")
check(code == 0 and "cycle-source" in out and "picture" in out, "wall fx: lists every setting with its value")
xml = open(os.path.join(os.path.dirname(os.path.realpath(w.__file__)), "..", "plasma", "living-ascii", "contents", "config", "main.xml")).read()
schema = {m.group(1): (m.group(2), m.group(3)) for m in _re.finditer(r'<entry name="(\w+)" type="(\w+)">(?:<label>.*?</label>)?<default>(.*?)</default>', xml)}
def same_default(kind, mine, theirs):
    if kind == "num":
        return float(mine) == float(theirs)
    if kind == "bool":
        return str(mine).lower() == theirs.lower()
    return str(mine).lower() == theirs.lower()
same = all(k in schema and same_default(v[0], v[1], schema[k][1]) for k, v in w.FX_KEYS.items())
check(same and set(schema) - {"Picture"} == set(w.FX_KEYS), "wall fx: same settings and defaults as the plugin (main.xml)")
check(w.key_code("Meta+Shift+W") == 0x12000057 and w.key_code("ctrl+alt+F2") == 0x0D000031, "wall panel key: shortcuts turned into KDE key codes")
run("off")
shutil.rmtree(d)
sys.exit(1 if fails else 0)
