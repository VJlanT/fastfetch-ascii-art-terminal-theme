#!/usr/bin/env python3
"""Tests for `wall`, without touching the real desktop: the Plasma calls are replaced
by a recorder, and pictures and state live in a temporary folder. Called by test.sh."""
import importlib.machinery
import io
import os
import shutil
import sys
import tempfile
import json
import time
from contextlib import redirect_stdout

os.environ.pop("__logo_current", None)    # the terminal running the tests has its own logo
w = importlib.machinery.SourceFileLoader("wall", os.path.expanduser("~/.local/lib/living-ascii/wall")).load_module()
d = tempfile.mkdtemp()
w.PICS, w.STATE_DIR = f"{d}/pics", f"{d}/state"
w.STATE = f"{d}/state/state.json"
w.SHELL_LOGO = f"{d}/shell-logo"
w.PRESETS = f"{d}/presets.json"              # never your saved configurations
os.makedirs(w.PICS)
names = ["Alpha", "Beta", "Gamma", "SmokinA", "SmokinB"]
for n in names:
    open(f"{w.PICS}/{n}.png", "w").close()
shown, desktop = [], {"saved": [{"screen": 0, "plugin": "org.kde.slideshow", "conf": {"SlideInterval": 300}}]}
w.show = lambda name, settings=None: shown.append(name)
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
# wall new: the new wallpapers now and next (the notification's button)
pics = w.pictures()
a_, b_ = [p for p in pics if p != w.load()["current"]][:2]
code, out = run("new", a_, b_, "NotThere")
check(code == 0 and shown[-1] == a_, "wall new: the first new one on screen now")
run("next")
check(shown[-1] == b_, "wall new: the other new ones come next")
check(run("new", "NotThere")[0] != 0, "wall new: refused when none is a wallpaper")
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
real_show = importlib.machinery.SourceFileLoader("wall2", os.path.expanduser("~/.local/lib/living-ascii/wall")).load_module().show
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
w.show = lambda name, settings=None: (shown.append(name), real_show.__globals__.update(
    load=w.load, plasma=w.plasma, LIVE_DIR=w.LIVE_DIR, PICS=w.PICS), real_show(name, settings))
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
check(same and set(schema) - {"Picture", "Veil"} == set(w.FX_KEYS), "wall fx: same settings and defaults as the plugin (main.xml)")
check(w.key_code("Meta+Shift+W") == 0x12000057 and w.key_code("ctrl+alt+F2") == 0x0D000031, "wall panel key: shortcuts turned into KDE key codes")

# wall random: a new mix at every picture, never the same twice, own settings back after
mine = {k: v[1] for k, v in w.FX_KEYS.items()}
mine.update(Transition="cut", ColourMode="white", Breathe=True)
w.fx_read = lambda: dict(mine)
w.LIVE_PATHS = [d]
check(run("live", "off")[0] == 0 and run("random", "on")[0] != 0, "wall random on: refused in still mode (nothing to mix)")
run("live", "on")
scripts.clear()
code, out = run("random", "on")
if code: print("      got:", out)
st = w.load()
check(code == 0 and st["random"]["saved"]["Transition"] == "cut" and 'writeConfig(k, settings[k])' in scripts[-1]
      and '"Transition"' in scripts[-1], "wall random on: own settings kept aside, a first mix written")
mixes = []
for _ in range(12):
    scripts.clear()
    run("next")
    mixes.append(w.load()["random"]["last"])
    if not ('"Transition"' in scripts[-1] and scripts[-1].index('"Transition"') < scripts[-1].index('"Picture"')):
        break
check(len(mixes) == 12, "wall random: every new picture comes with a new mix, written before the picture")
check(all(sum(a[k] != b[k] for k in a) >= 3 for a, b in zip(mixes, mixes[1:])), "wall random: never the same mix twice in a row (3 settings change at least)")
check(all(m["Transition"] != "cut" and m["ColourMode"] != "white" for m in mixes) and len({m["Transition"] for m in mixes}) > 1,
      "wall random: only lively choices (no cut, no plain white), and they vary")
ok, last = True, None
for _ in range(2000):
    m = w.random_mix(last)
    moving = m["Breathe"] + m["Drift"]
    ok &= moving <= 1 and not (moving and m["Transition"] == "focus")
    ok &= m["Shimmer"] + m["Ripple"] + m["Decay"] <= 2 and m["Sweep"] + m["Sunlight"] + m["Crt"] + m["ColourSweep"] <= 1
    ok &= last is None or m["Transition"] != last["Transition"]
    ok &= 3 <= sum(m[k] for k in w.MIX_KEYS) <= 4
    last = m
check(ok, "wall random: 3 or 4 effects, by family (one motion at most, none after focus; one light; two character effects), no transition twice")
before = w.load()["random"]["last"]
code, out = run("random", "now")
check(code == 0 and w.load()["random"]["last"] != before, "wall random now: a new mix without changing the picture")
scripts.clear()
code, out = run("random", "off")
check(code == 0 and w.load()["random"] is None and '"cut"' in scripts[-1] and '"white"' in scripts[-1], "wall random off: own settings written back")
scripts.clear()
run("next")
check('"Transition"' not in scripts[-1], "wall random off: pictures come with no mix again")
check(run("random", "off")[0] != 0 and run("random", "now")[0] != 0, "wall random: off or now when not on, refused")

# calmer by the hour: day, evening (19h), night (22h-7h)
check([w.mood_of(h) for h in (6.9, 7, 18.9, 19, 21.9, 22, 0, 3)] == ["night", "day", "day", "evening", "evening", "night", "night", "night"],
      "wall random calm: day from 7h, evening from 19h, night from 22h")
ok, last = True, None
for _ in range(1500):
    m = w.random_mix(last, w.MOODS["night"]); last = m
    n = sum(m[k] for k in w.MIX_KEYS)
    ok &= 1 <= n <= 2 and m["Transition"] in ("fade", "morph") and m["ColourMode"] != "boosted"
    ok &= not any(m[k] for k in ("Breathe", "Ripple", "Decay", "Sweep", "Sunlight", "Crt", "ColourSweep"))
check(ok, "wall random at night: 1 or 2 slow effects (dust, drift, shimmer), fade or morph, no boosted colours")
ok, last = True, None
for _ in range(1500):
    m = w.random_mix(last, w.MOODS["evening"]); last = m
    ok &= 2 <= sum(m[k] for k in w.MIX_KEYS) <= 3 and m["Transition"] != "focus" and not m["Crt"] and not m["Breathe"]
check(ok, "wall random in the evening: 2 or 3 effects, no focus, no old screen, no breathing")
mine.update(Speed=1.5, NightDim=False)
run("random", "on")
for mood, speed, dim in (("night", 0.98, True), ("evening", 1.2, False), ("day", 1.5, False)):
    w.mood_now = lambda st, _m=mood: _m
    run("random", "now")
    m = w.load()["random"]["last"]
    ok = abs(m["Speed"] - speed) < 0.01 and m["NightDim"] is dim and m["_mood"] == mood
    check(ok, f"wall random ({mood}): your speed x{w.MOODS[mood]['speed']}, dimmed: {dim}")
scripts.clear()
run("random", "off")
check('"Speed": 1.5' in scripts[-1] and '"NightDim": false' in scripts[-1], "wall random off: your own speed and dimming back")
real_mood_now = w.mood_now
w.mood_now = lambda st: real_mood_now(st)
st = w.load(); st["calm"] = False; w.save(st)
check(w.mood_now(w.load()) == "day", "wall random calm off: the day mix at every hour")
run("random", "calm", "on")
check(w.load()["calm"] is True, "wall random calm on")

# the next change, for the sidebar's countdown: the first whole minute of the timer
# once the interval is over; none when paused
st = w.load(); st.update(on=True, paused=False, test=None, every=300, changed=1000.0); w.save(st)
code, out = run("json")
check(json.loads(out)["next_at"] == 1320, "wall json: next_at, the minute the timer changes the picture")
st = w.load(); st["paused"] = True; w.save(st)
check(json.loads(run("json")[1])["next_at"] is None, "wall json: no next_at while paused")
st = w.load(); st["paused"] = False; w.save(st)

# saved configurations: save, check (on now, kept), uncheck (back to before), random, delete
w.PRESETS = f"{d}/presets.json"
w.VEIL_WAIT = 0
run("random", "off")
mine.update(Transition="fade", Dust=True, Ripple=False, Fps=45)
check(run("preset", "save", "Calm")[0] == 0, "wall preset save: the current settings under a name")
mine.update(Transition="typein", Dust=False, Ripple=True)
run("preset", "save", "Lively")
saved = w.presets_load()["presets"]
check([p["name"] for p in saved] == ["Calm", "Lively"] and saved[0]["settings"]["Dust"] is True
      and "Fps" not in saved[0]["settings"] and w.presets_load()["on"] is None,
      "wall preset save: the look only (not the frames per second), none checked")
mine.update(Transition="cut", Dust=False, Ripple=False)          # "your" settings before checking
scripts.clear()
run("preset", "check", "calm")
check(len(scripts) == 2 and '"Veil"' in scripts[0] and '"fade"' in scripts[1] and w.presets_load()["on"]["name"] == "Calm",
      "wall preset check: a transition (Veil), then the configuration on now")
scripts.clear(); run("next")
check('"Transition"' not in scripts[-1], "wall preset check: kept at the next picture")
run("preset", "check", "Lively")
d_ = w.presets_load()
check(d_["on"]["name"] == "Lively" and d_["before"]["Transition"] == "cut", "wall preset check: one at a time, before stays your own")
scripts.clear(); run("preset", "uncheck")
check('"cut"' in scripts[-1] and w.presets_load()["on"] is None, "wall preset uncheck: your settings from before are back")
check(run("preset", "uncheck")[0] != 0, "wall preset uncheck: refused when none is checked")
run("preset", "random")
check(w.presets_load()["on"]["name"] in ("Calm", "Lively"), "wall preset random: one of the saved ones, checked")
scripts.clear(); run("preset", "random", "all")
d_ = w.presets_load()
check(d_["on"]["name"] == "random" and d_["before"]["Transition"] == "cut" and '"Veil"' in scripts[0],
      "wall preset random all: a random mix of everything, checked, before kept")
code, out = run("preset")
check(code == 0 and "[x] (random mix)" in out and "[ ] Calm" in out, "wall preset: the list, with [x] on the one on now")
run("preset", "check", "Lively")
scripts.clear()
check(run("preset", "delete", "Lively")[0] == 0 and [p["name"] for p in w.presets_load()["presets"]] == ["Calm"]
      and '"cut"' in scripts[-1] and w.presets_load()["on"] is None, "wall preset delete: the checked one goes, your settings back")
scripts.clear()
check(run("preset", "use", "Calm")[0] == 0 and '"fade"' in scripts[-1] and '"Picture"' not in scripts[-1]
      and w.presets_load()["on"] is None, "wall preset use: put on now, nothing kept aside")

# bans: what never comes in a mix; with nearly everything banned, still a mix (what is left)
st = w.load(); st["banned"] = ["breathe", "drift", "transition morph", "colours duo", "cycling", "fireflies"]; w.save(st)
mixes = [w.random_mix(None, m, st["banned"]) for m in w.MOODS.values() for _ in range(60)]
check(not any(m["Breathe"] or m["Drift"] or m["Cycle"] or m["Fireflies"] or m["Transition"] == "morph" or m["ColourMode"] == "duo"
              for m in mixes), "wall mix ban: nothing banned ever comes in a mix, in any mode")
every = [b for b in w.BANNABLE_IDS if b != "transition fade"]
mixes = [w.random_mix(None, w.MOODS["vivid"], every) for _ in range(20)]
check(all(m["Transition"] == "fade" and not any(m[k] for k in w.MIX_KEYS) and m["ColourMode"] == "original" for m in mixes),
      "wall mix ban: all but one transition banned: still a mix, with what is left")
st["banned"] = []; w.save(st)
check(run("random", "ban", "ripple")[0] == 0 and run("random", "ban", "transition type")[0] == 0
      and w.load()["banned"] == ["transition typein", "ripple"], "wall mix ban: by name or part of it, in the list's order")
check(run("random", "ban", "c")[0] != 0 and run("random", "ban", "nothing")[0] != 0, "wall mix ban: a word that names several, or none, refused")
run("random", "allow", "ripple")
check(w.load()["banned"] == ["transition typein"] and "[x] transition typein" in run("random", "bans")[1],
      "wall mix allow: back in the mix; bans lists them")
check(json.loads(run("json")[1])["banned"] == ["transition typein"], "wall json: the bans, for the sidebar")
st = w.load(); st["banned"] = []; w.save(st)

# saved configurations taking turns: one per picture, each once before any comes again
mine.update(Transition="typein", Dust=False, Ripple=True); run("preset", "save", "Lively")
mine.update(Transition="morph", Shimmer=True); run("preset", "save", "Third")
mine.update(Transition="cut", Shimmer=False, Ripple=False)
run("random", "on")
scripts.clear()
code, out = run("preset", "turns", "on")
st = w.load()
check(code == 0 and st["random"] is None and st["rotation"]["saved"]["Transition"] == "cut"
      and st["rotation"]["last"] in ("Calm", "Lively", "Third"), "wall config turns on: the mix steps aside, your settings kept aside")
seen = [st["rotation"]["last"]]
for _ in range(5):
    scripts.clear(); run("next")
    seen.append(w.load()["rotation"]["last"])
    if not ('"Transition"' in scripts[-1] and scripts[-1].index('"Transition"') < scripts[-1].index('"Picture"')):
        break
check(len(seen) == 6 and sorted(seen[:3]) == sorted(seen[3:]) == ["Calm", "Lively", "Third"]
      and all(a != b for a, b in zip(seen, seen[1:])), "wall config turns: one per picture, each once in a round, never twice in a row")
run("preset", "in", "calm"); run("preset", "in", "third")
for _ in range(6): run("next")
check(w.load()["rotation"]["last"] in ("Calm", "Third") and json.loads(run("json")[1])["turn_all"] is False,
      "wall config in: only the marked ones take turns")
run("preset", "out", "calm"); run("preset", "out", "third")
check(json.loads(run("json")[1])["turn_all"] is True, "wall config out: none marked, all take turns")
run("random", "on")
check(w.load()["rotation"] is None and w.load()["random"]["saved"]["Transition"] == "cut", "wall mix on: the turns stop (one or the other)")
run("random", "off"); run("preset", "turns", "on")
scripts.clear(); run("preset", "turns", "off")
check(w.load()["rotation"] is None and '"cut"' in scripts[-1], "wall config turns off: your own settings back")
check(run("preset", "rename", "Third", "to", "Last")[0] == 0 and [p["name"] for p in w.presets_load()["presets"]] == ["Calm", "Lively", "Last"]
      and run("preset", "rename", "Last", "to", "calm")[0] != 0, "wall config rename: a new name (not one already taken)")

# wall audio: the sound level for the music pulse (no sound card needed: made-up samples)
import array as _array, math as _math
quiet = [_array.array("h", [0] * 512).tobytes()] * 10
loud = [_array.array("h", [int(12000 * _math.sin(i * 0.05)) for i in range(512)]).tobytes()] * 10
got = list(w.audio_levels(quiet + loud + quiet * 3))
check(got[9] == (0.0, 0.0) and got[19][0] > 0.5 and got[19][1] > 0.3, "wall audio: silence is 0, music rises (level and bass)")
check(got[-1][0] < got[19][0] * 0.3, "wall audio: it falls back slowly once the music stops")

# wall test: stops everything, shows test pictures, then puts the desktop back exactly
tdir = f"{d}/sizes"
os.makedirs(tdir)
for f in ["a - 150.png", "a - 200.png", "b - 150.png"]:
    open(f"{tdir}/{f}", "w").close()
w.LIVE_PATHS = [d]
run("live", "on")
run("set", "Beta")
st = w.load()
st["every"], st["changed"] = 600, time.time() - 100          # 500 s left before the next change
w.save(st)
desktop["saved"] = [{"screen": 0, "plugin": "fastfetch.livingascii", "conf": {"Picture": "{beta}"}}]
desktop.pop("restored", None)
scripts.clear()
code, out = run("test", "on", tdir)
check(code == 0 and "a%20-%20150.png" in scripts[-1] and "org.kde.image" in scripts[-1] and "1/3" in out,
      "wall test on: the desktop shows the first test picture")
n = len(shown)
st = w.load(); st["changed"] -= 10 ** 6; w.save(st)
run("tick")
check(len(shown) == n, "wall test: the timer changes nothing")
check(run("next")[0] != 0 and run("set", "Gamma")[0] != 0 and run("live", "off")[0] != 0 and len(shown) == n,
      "wall test: picture and mode commands wait until test mode is off")
run("test", "next"); run("test", "next")
check("b%20-%20150.png" in scripts[-1], "wall test next: through the folder")
run("test", "next")
check("a%20-%20150.png" in scripts[-1], "wall test next: back to the first after the last")
run("test", "set", "200")
check("a%20-%20200.png" in scripts[-1] and w.load()["test"]["index"] == 1, "wall test set: by part of the name")
run("test", "prev")
check(w.load()["test"]["index"] == 0, "wall test prev")
code, out = run("test", "off")
st = w.load()
check(code == 0 and desktop.get("restored") == desktop["saved"] and st["test"] is None,
      "wall test off: the desktop exactly as before (plugin and picture)")
check(abs((st["every"] - (time.time() - st["changed"])) - 500) < 5, "wall test off: the slideshow goes on with the time it had left")
check(run("test", "off")[0] != 0 and run("test", "on", f"{d}/nothing")[0] != 0, "wall test: off twice, or an empty folder, refused")

# live samples in test mode: picture + settings, and the settings come back after
sdir = f"{d}/fx-samples"
os.makedirs(sdir)
json.dump({"picture": "Gamma", "settings": {"Drift": True, "Cursor": True}}, open(f"{sdir}/01 drift - Gamma.json", "w"))
open(f"{sdir}/02 still.png", "w").close()
mine.update(Drift=False, Transition="morph")
scripts.clear()
code, out = run("test", "on", sdir)
last = scripts[-1]
check(code == 0 and "fastfetch.livingascii" in last and '"Drift":true' in last.replace(" ", "") and '"Ripple":false' in last.replace(" ", "")
      and "Gamma.jpg" in last and last.index('"Drift"') < last.index('"Picture"'),
      "wall test (sample): the living wallpaper gets the sample's settings (other effects off), then its picture")
check('"ColourMode":"original"' in last.replace(" ", "") and '"Cycle":false' in last.replace(" ", ""),
      "wall test (sample): the colours as the picture's, unless the sample changes them (a cycling one does not stay)")
run("test", "next")
check("org.kde.image" in scripts[-1], "wall test (sample): still pictures and samples in one folder")
scripts.clear()
run("test", "off")
check(any('"Transition"' in x and '"morph"' in x and '"Drift"' in x for x in scripts) and w.load()["test"] is None,
      "wall test off (samples): your own effect settings are written back")
check(w.load()["test_folder"] == sdir and w.test_folder(w.load()) == sdir, "wall test: the folder used last is the one next time")
os.remove(f"{sdir}/01 drift - Gamma.json"); os.remove(f"{sdir}/02 still.png")
check(w.test_folder(w.load()) != sdir, "wall test: an emptied folder is not used any more")
# the sidebar's inbox line: how many phone pictures wait to be named
w.INBOX = f"{d}/to-name"; os.makedirs(w.INBOX)
for f in ("a.jpg", "b.GIF", "c.webp", "notes.txt"): open(f"{w.INBOX}/{f}", "w").close()
check(w.inbox_waiting() == 3, "wall json: counts the pictures waiting in To_name (not other files)")
w.INBOX = f"{d}/nowhere"
check(w.inbox_waiting() == 0, "wall json: no To_name folder, nothing waiting")
# the commands list (liv all, the sidebar's help): fits the sidebar, groups in one block each
groups = [g for g, *_ in w.commands()]
check(all(len(t) <= 20 for *_, t in w.commands()) and all(len(c) <= 18 for _, c, _, _ in w.commands()),
      "wall commands: every line fits the sidebar")
check(len(set(groups)) == len([g for i, g in enumerate(groups) if i == 0 or groups[i - 1] != g]),
      "wall commands: each group in one block")
# liv stop / liv start: a black screen and nothing running, then everything back
calls, painted = [], []
w.systemctl = lambda *a: (calls.append(a), type("R", (), {"stdout": "enabled\n" if a[0] == "is-enabled" else ""})())[1]
w.EXTEND_LOCK = f"{d}/extend.lock"
w.PUDDLE_LOCK = f"{d}/puddle.lock"
w.EXT_EDGE_LOCK = f"{d}/ext-edges.lock"
plasma_was, w.plasma = w.plasma, lambda script: painted.append(script) or ""
run("on")
before = w.load()["current"]
code, out = run("stop")
st = w.load()
check(code == 0 and st["stopped"] and not st["on"] and any("org.kde.color" in x and "#000000" in x for x in painted),
      "wall stop: a black screen, the slideshow off")
check(("disable", "--now", *w.UNITS) in calls and ("stop", *w.WORKERS) in calls,
      "wall stop: the background work stopped, and kept off after a restart")
check(st["stopped"]["wallpaper"] == desktop["saved"] and st["stopped"]["on"], "wall stop: what was on screen is kept")
code, out = run("next")
check(code != 0 and "stopped" in out, "wall stop: other commands wait for liv start")
code, out = run("stop")
check(code != 0 and "already" in out, "wall stop: twice does nothing")
calls.clear(); desktop.pop("restored", None)
code, out = run("start")
st = w.load()
check(code == 0 and ("enable", "--now", *w.UNITS) in calls and desktop.get("restored") == desktop["saved"]
      and st["on"] and st["stopped"] is None and st["current"] == before,
      "wall start: everything back: the background work, the wallpaper, the slideshow on the same picture")
code, out = run("start")
check(code != 0 and "not stopped" in out, "wall start: when not stopped, says so")
w.plasma = plasma_was
run("off")
shutil.rmtree(d)
sys.exit(1 if fails else 0)
