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
shutil.rmtree(d)
sys.exit(1 if fails else 0)
