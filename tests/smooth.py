#!/usr/bin/env python3
"""Smoothness of the living wallpaper: nothing may pop. For each effect (and each thing
that shapes a picture: colours, columns, dark edges...), the wallpaper is played on an
invisible screen (KWin's virtual one) through five moments:

    it comes with a new picture, stays across another change, goes with a third,
    is turned on alone, and off alone

and a small capture of every frame is compared with the one before. A change much
bigger than the changes around it, in one frame, is a pop: the scenario fails, and the
two frames are kept to look at. The transitions themselves change the picture, but
gradually, frame after frame: they pass.

    smooth.py              every scenario
    smooth.py dust fireflies    only these
    smooth.py --keep       keep all the frames (in the folder it prints)

Needs qml6, kwin_wayland, dbus-run-session, and at least 3 pictures made for the living wallpaper.
Called by test.sh."""
import glob
import json
import os
import shutil
import statistics
import subprocess
import sys
import tempfile
import urllib.parse

import cairo

HERE = os.path.dirname(os.path.abspath(__file__))
LIVE_DIR = os.path.expanduser("~/.local/share/fastfetch-ascii-art-terminal-theme/live")
# transitions played slowly (6 s): frame to frame they change very little, so whatever
# would jump at their start (the leaving picture touched) stands out
BASE = {"Transition": "morph", "Cycle": False, "Speed": 0.3, "Fps": 30}
AT_ONCE = 7                       # scenarios played side by side

# effect -> the settings that turn it on (shown in the report by the effect's name)
SCENARIOS = {
    "shimmer": {"Shimmer": True, "ShimmerAmount": 0.05},
    "sweep": {"Sweep": True, "SweepEvery": 4},
    "colour sweep": {"ColourSweep": True, "SweepEvery": 4},
    "ripple": {"Ripple": True, "RippleEvery": 8},
    "decay": {"Decay": True, "DecayEvery": 10},
    "old screen": {"Crt": True},
    "sunlight": {"Sunlight": True, "LightFrom": 0, "LightTo": 24},
    "dust": {"Dust": True},
    "fireflies": {"Fireflies": True},
    "drift": {"Drift": True, "DriftPeriod": 20},
    "breathe": {"Breathe": True, "BreathePeriod": 6},
    "night dim": {"NightDim": True},
    "terminal cursor": {"Cursor": True},
    "dark edges": {"DarkEdges": "dark"},
    "dust through": {"Dust": True, "DustThrough": "dark"},
    "colour mode": {"ColourMode": "mono"},
    "palette": {"ColourMode": "palette", "Palette": "spread"},
    "colour cycle": {"Cycle": True},
    "columns": {"Columns": 120},
    "mix": {"Drift": True, "Dust": True, "Fireflies": True, "Sweep": True, "ColourMode": "duo", "DarkEdges": "dark"},
}
# these change abruptly by design (a terminal's cursor blinks and types, an old screen
# flickers, breathing changes the columns one at a time): only the 2 s after each moment
# are looked at, not their own rhythm
BY_DESIGN = {"terminal cursor", "old screen", "breathe"}
# the moments: (seconds, settings on?, picture 0-2 or None for no new picture, what it is)
MOMENTS = [(0, False, 0, None), (3, True, 1, "comes with a picture"), (13, True, 2, "stays across a change"),
           (23, False, 0, "goes with a picture"), (33, True, None, "turned on alone"),
           (38, False, None, "turned off alone")]
CAPTURE, END = 2.0, 43.0
# a few more: a period changed while the effect runs (its rhythm must go on)
RHYTHMS = {
    "periods changed": ({"Sweep": True, "SweepEvery": 4, "Drift": True, "DriftPeriod": 20,
                         "Ripple": True, "RippleEvery": 8, "Cycle": True, "CyclePeriod": 2.5},
                        {"SweepEvery": 9, "DriftPeriod": 50, "RippleEvery": 20, "CyclePeriod": 6}),
}


def dark_frame(d):
    """How much of a picture its dark edges would melt (from its edge map), 0-1."""
    edge = urllib.parse.unquote((d.get("edge") or "")[len("file://"):])
    if not edge or not os.path.exists(edge):
        return 0
    s = cairo.ImageSurface.create_from_png(edge)
    data = bytes(s.get_data())[::4]
    return sum(1 for v in data if v < 34) / max(1, len(data))


def pictures():
    """3 pictures with a photo (no GIF: its frames change by themselves): the two with the
    most dark frame around them (so dark edges and dust through show), and another."""
    found = []
    for f in sorted(glob.glob(os.path.join(LIVE_DIR, "*.json"))):
        try:
            with open(f, encoding="utf-8") as fh:
                d = json.load(fh)
        except (OSError, ValueError):
            continue
        photo = urllib.parse.unquote((d.get("photo") or "")[len("file://"):])
        if photo and not d.get("frames") and os.path.exists(photo):
            found.append(d)
    if len(found) < 3:
        return None
    dark = sorted(found, key=dark_frame, reverse=True)
    other = next(d for d in found[len(found) // 2:] + found if d is not dark[0] and d is not dark[1])
    return [dark[0], dark[1], other]


def plans(pics, only):
    out = {}
    for name, on in SCENARIOS.items():
        if only and name not in only:
            continue
        steps = []
        for at, is_on, pic, _ in MOMENTS:
            cfg = dict(BASE, **on) if is_on else dict(BASE)
            steps.append({"at": at, "cfg": cfg, "picture": pics[pic] if pic is not None else None})
        out[name] = {"steps": steps, "capture": CAPTURE, "end": END, "only_moments": name in BY_DESIGN,
                     "moments": [(at, what) for at, _, _, what in MOMENTS if what]}
    for name, (on, changed) in RHYTHMS.items():
        if only and name not in only:
            continue
        a = dict(BASE, **on)
        b = dict(a, **changed)
        out[name] = {"steps": [{"at": 0, "cfg": a, "picture": pics[0]}, {"at": 6, "cfg": b, "picture": None},
                               {"at": 12, "cfg": a, "picture": None}],
                     "capture": CAPTURE, "end": 17.0,
                     "moments": [(6, "periods changed"), (12, "periods back")]}
    samples = os.path.expanduser("~/Pictures/wall-effects-test")
    if (not only or "your test samples" in only) and os.path.isdir(samples):
        plan = your_samples(samples)
        if plan:
            out["your test samples"] = plan
    return out


def your_samples(folder):
    """The samples of your effects test folder, one after the other and back to the first,
    with the settings liv test gives them."""
    import importlib.machinery
    try:
        w = importlib.machinery.SourceFileLoader("wall", os.path.expanduser("~/.local/lib/living-ascii/wall")).load_module()
    except (OSError, ImportError):
        return None
    files = sorted((f for f in os.listdir(folder) if f.lower().endswith(".json")), key=str.lower)
    steps, moments, every, prev = [], [], 10.5, {}
    for i, f in enumerate(files + files[:1]):
        try:
            with open(os.path.join(folder, f), encoding="utf-8") as fh:
                sample = json.load(fh)
        except (OSError, ValueError):
            continue
        settings = {k: False for k in w.SAMPLE_OFF}
        settings.update(DarkEdges="keep", DustThrough="off")
        settings.update(sample.get("settings", {}))
        pic = sample.get("data") or w.live_data(sample.get("picture", ""))   # as liv test shows it
        if not pic.get("photo"):
            continue
        at = 0.5 + len(steps) * every
        steps.append({"at": at, "cfg": dict(BASE, **settings), "picture": pic})
        if steps[1:]:
            blinks = any(settings.get(k) for k in ("Cursor", "Crt")) or any(prev.get(k) for k in ("Cursor", "Crt"))
            moments.append((at, "to " + os.path.splitext(f)[0], 1.0 if blinks else every - 0.5))
        prev = settings
    if len(steps) < 2:
        return None
    return {"steps": steps, "capture": CAPTURE, "end": steps[-1]["at"] + every, "moments": moments,
            "only_moments": True}


def load(path):
    return cairo.ImageSurface.create_from_png(path)


def change(a, b):
    """How much the picture changed between two frames: the mean colour difference of
    its pixels, 0-1 (cairo works it out: fast without numpy)."""
    w, h = a.get_width(), a.get_height()
    d = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    c = cairo.Context(d)
    c.set_source_surface(a); c.paint()
    c.set_operator(cairo.OPERATOR_DIFFERENCE)
    c.set_source_surface(b); c.paint()
    d.flush()
    data = bytes(d.get_data())
    return (sum(data) - sum(data[3::4])) / (w * h * 3 * 255)


def pops(folder, moments, only_moments=False):
    """The frames that changed much more than the frames around them."""
    files = sorted(glob.glob(os.path.join(folder, "*.png")))
    times = [int(os.path.basename(f)[:-4]) / 1000 for f in files]
    frames = [load(f) for f in files]
    d = [change(frames[i - 1], frames[i]) for i in range(1, len(frames))]
    found = []
    for i, x in enumerate(d):
        around = d[max(0, i - 8):i] + d[i + 1:i + 9]
        if not around:
            continue
        if x > 4 * statistics.median(around) + 2e-4 and x > 1.5 * max(around):
            t = times[i + 1]
            if only_moments and not any(m[0] <= t <= m[0] + (m[2] if len(m) > 2 else 2.0) for m in moments):
                continue
            what = "before anything changed"
            for at, m, *_ in moments:
                if t >= at:
                    what = f"{m}, +{t - at:.1f} s"
            found.append((t, x, what, files[i], files[i + 1]))
    return found


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    keep = "--keep" in sys.argv
    if not shutil.which("qml6") or not shutil.which("kwin_wayland") or not shutil.which("dbus-run-session"):
        print("SKIP  smoothness: needs qml6, kwin_wayland and dbus-run-session")
        return 0
    pics = pictures()
    if not pics:
        print("SKIP  smoothness: needs 3 pictures made for the living wallpaper")
        return 0
    todo = plans(pics, set(args))
    if not todo:
        sys.exit(f"smooth.py: no scenario called {', '.join(args)} (there are: {', '.join(list(SCENARIOS) + list(RHYTHMS))})")
    work = tempfile.mkdtemp(prefix="liv-smooth-")
    names = list(todo)
    runs = []
    for i, name in enumerate(names):
        folder = os.path.join(work, f"s{i:02d}")
        os.makedirs(folder)
        with open(folder + ".json", "w", encoding="utf-8") as f:
            json.dump(todo[name], f)
        runs.append((name, folder))
    # all of them inside one invisible KWin, a few at a time
    script = os.path.join(work, "run.sh")
    with open(script, "w") as f:
        f.write("#!/bin/bash\nexport QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=wayland\n")
        play = lambda folder: f"qml6 {HERE}/smooth.qml -- {folder}.json {folder} >/dev/null 2>&1"
        long = [r for r in runs if todo[r[0]]["end"] > 60]          # (your samples: on their own, all along)
        short = [r for r in runs if r not in long]
        for _, folder in long:
            f.write(play(folder) + " &\nlongs=\"$longs $!\"\n")
        for k in range(0, len(short), AT_ONCE):
            f.write("pids=\n")
            for _, folder in short[k:k + AT_ONCE]:
                f.write(play(folder) + " &\npids=\"$pids $!\"\n")
            f.write("wait $pids\n")
        f.write("wait\n")
    os.chmod(script, 0o755)
    sock = f"liv-smooth-{os.getpid()}"
    # on a bus of its own: on yours, this KWin would take over your KWin's shortcuts and,
    # when it ends, leave them off (alt+tab and every other KWin shortcut dead)
    subprocess.run(["dbus-run-session", "--", "kwin_wayland", "--virtual", "--no-lockscreen", "--no-global-shortcuts", "--socket", sock,
                    "--width", "1920", "--height", "1080", "--exit-with-session", script],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                   env=dict(os.environ, WAYLAND_DISPLAY=sock),
                   timeout=120 + max(sum(todo[n]["end"] + 10 for n, _ in runs) / AT_ONCE,
                                     max(todo[n]["end"] for n, _ in runs)) * 1.5)
    fails = 0
    for name, folder in runs:
        n = len(glob.glob(os.path.join(folder, "*.png")))
        if n < 50:
            print(f"FAIL  smooth: {name}: only {n} frames captured")
            fails += 1
            continue
        found = pops(folder, todo[name]["moments"], todo[name].get("only_moments", False))
        if not found:
            print(f"PASS  smooth: {name}")
            continue
        fails += 1
        t, x, what, a, b = max(found, key=lambda f: f[1])
        keepdir = os.path.join(tempfile.gettempdir(), "liv-smooth-pops")
        os.makedirs(keepdir, exist_ok=True)
        stem = name.replace(" ", "-")
        shutil.copy(a, os.path.join(keepdir, f"{stem}-before.png"))
        shutil.copy(b, os.path.join(keepdir, f"{stem}-after.png"))
        more = f" (and {len(found) - 1} more)" if len(found) > 1 else ""
        print(f"FAIL  smooth: {name}: a pop at {t:.1f} s ({what}), {x:.4f}{more}; frames in {keepdir}/{stem}-*.png")
    if keep:
        print(f"frames kept in {work}")
    else:
        shutil.rmtree(work, ignore_errors=True)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
