"""settings (liv settings) in a throwaway home: the folders of the system's language,
a folder changed with its pictures going along, the file kept as it was, the terminal,
the watcher following the photos folder. Nothing of yours touched."""
import importlib.machinery
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.realpath(__file__))
d = tempfile.mkdtemp()
os.environ["HOME"] = d
os.environ.pop("LIV_CONF", None)
bin_ = os.path.join(d, "bin")
os.makedirs(bin_)
with open(os.path.join(bin_, "systemctl"), "w") as f:
    f.write(f"#!/bin/sh\necho \"$*\" >> {d}/systemctl.log\n[ \"$2\" = is-enabled ] && exit 0\nexit 0\n")
os.chmod(os.path.join(bin_, "systemctl"), 0o755)
os.environ["PATH"] = bin_ + ":" + os.environ["PATH"]
os.makedirs(os.path.join(d, ".config"))
open(os.path.join(d, ".config", "user-dirs.dirs"), "w").write(
    'XDG_PICTURES_DIR="$HOME/Images"\nXDG_DOWNLOAD_DIR="$HOME/Téléchargements"\n')
PROG = os.path.join(HERE, "..", "bin", "settings")
S = importlib.machinery.SourceFileLoader("settings_t", PROG).load_module()
conf = os.path.join(d, ".config", "logo-convert.conf")


def check(ok, what):
    print(("PASS  " if ok else "FAIL  ") + what)


def refused(f):
    try:
        f()
    except SystemExit as e:
        return e.code not in (0, None)
    return False


def run(*a):
    return subprocess.run([sys.executable, PROG, *a], capture_output=True, text=True)


check(S.get("photos_in") == os.path.join(d, "Images", "logos-in") and S.get("inbox_to") == os.path.join(d, "Téléchargements", "To_name")
      and S.get("tests_dir") == os.path.join(d, "Images"),
      "settings: the folders follow the system's own (Images, Téléchargements in French)")
out = run().stdout
check(all(k in out for k in S.SETTINGS) and "(default)" in out, "liv settings: every setting listed, with what it is for")

open(conf, "w").write("# my settings\nmax_rows = 45   # tall\nkeep = A, B\n")
S.put("font", "Iosevka")
S.put("keep", "A, B, C")
text = open(conf).read()
check(text.startswith("# my settings\nmax_rows = 45   # tall\nkeep = A, B, C\n") and "font = Iosevka" in text and S.get("font") == "Iosevka",
      "settings: one changed in place, one added, the rest of the file (comments too) as it was")
S.put("font", None)
check("font" not in open(conf).read() and S.get("font") == S.SETTINGS["font"][0], "settings unset: the default again")

old = S.get("photos_in")
os.makedirs(os.path.join(old, "done"))
open(os.path.join(old, "done", "Mine.jpg"), "w").write("photo")
r = run("set", "photos_in", "~/Art/in")
new = os.path.join(d, "Art", "in")
check(r.returncode == 0 and os.path.exists(os.path.join(new, "done", "Mine.jpg")) and not os.path.exists(old)
      and os.path.isfile(os.path.join(new, S.MARK)) and "photos_in = ~/Art/in" in open(conf).read(),
      "liv settings set photos_in: its photos go along, the new folder marked as its own")
drop = os.path.join(d, ".config", "systemd", "user", "logo-convert.path.d", "folder.conf")
check(os.path.isfile(drop) and f"PathChanged=\nPathChanged={new}\n" in open(drop).read() and "daemon-reload" in open(os.path.join(d, "systemctl.log")).read(),
      "liv settings set photos_in: the watcher looks there (a drop-in, systemd reloaded)")
busy = os.path.join(d, "busy"); os.makedirs(busy); open(os.path.join(busy, "holiday.jpg"), "w").close()
r = run("set", "wallpapers_dir", busy)
check(r.returncode != 0 and os.listdir(busy) == ["holiday.jpg"] and "wallpapers_dir" not in open(conf).read(),
      "liv settings set: a folder with files of yours already: refused (the programs tidy their own folder)")
check(run("set", "photos_in", "~").returncode != 0, "liv settings set: the home folder itself: refused")
r = run("unset", "photos_in")
check(r.returncode == 0 and os.path.exists(os.path.join(old, "done", "Mine.jpg")) and not os.path.exists(drop)
      and "photos_in" not in open(conf).read(), "liv settings unset photos_in: back to the default folder, the photos too, no drop-in")

check(S.ours(S.get("wallpapers_dir")) and not S.ours(busy), "settings: the default folder is its own; a folder of yours is not (nothing taken out of it)")

S.put("terminal", "kitty")
check(S.terminal(["liv", "inbox"]) == ["kitty", "--hold", "liv", "inbox"], "settings terminal: a known one, the right way to keep it open")
S.put("terminal", "wezterm start --")
check(S.terminal(["liv", "inbox"]) == ["wezterm", "start", "--", "liv", "inbox"], "settings terminal: any other, as a command line")
check(refused(lambda: S.set_cmd("inbox", "x:y")), "liv settings set inbox: refused (liv inbox setup chooses it)")

shutil.rmtree(d)
