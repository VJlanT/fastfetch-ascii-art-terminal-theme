"""logo-inbox against a stand-in rclone (a local folder plays the Drive folder),
in a throwaway home: no Google account, nothing of yours touched."""
import importlib.machinery
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.realpath(__file__))
d = tempfile.mkdtemp()
os.environ["HOME"] = d
drive = os.path.join(d, "drive")
bin_ = os.path.join(d, "bin")
os.makedirs(drive); os.makedirs(bin_)
with open(os.path.join(bin_, "rclone"), "w") as f:      # listremotes, move REMOTE DEST, lsf
    f.write(f"""#!/bin/sh
[ -e {d}/offline ] && {{ echo "no network" >&2; exit 1; }}
case "$1" in
  listremotes) echo gdrive: ;;
  lsf) ls {drive} ;;
  move) for x in {drive}/*; do case "$(echo "$x" | tr A-Z a-z)" in *.jpg|*.jpeg|*.gif|*.png|*.webp) mv "$x" "$3/";; esac; done ;;
esac
""")
os.chmod(os.path.join(bin_, "rclone"), 0o755)
os.environ["PATH"] = bin_ + ":" + os.environ["PATH"]
m = importlib.machinery.SourceFileLoader("inbox", os.path.join(HERE, "..", "bin", "logo-inbox")).load_module()
told = []
m.notify = lambda names, skipped=0: told.append(list(names))


def check(ok, what):
    print(("PASS  " if ok else "FAIL  ") + what)


made = [0]


def make(name, fmt="mjpeg"):
    made[0] += 1                                   # each picture different (duplicates are skipped)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "lavfi", "-i", f"testsrc2=s={60 + 2 * made[0]}x48", "-frames:v", "1",
                    "-c:v", "png" if name.endswith(".png") else "mjpeg", os.path.join(drive, name)], check=True)


dest = os.path.join(d, "Downloads", "To_name")
os.makedirs(dest)
open(os.path.join(dest, "IMG_1.jpg"), "w").write("already here")
make("IMG_1.jpg"); make("Screenshot.PNG".replace("PNG", "png")); make("photo.JPEG")
open(os.path.join(drive, "notes.txt"), "w").write("not a picture")
open(os.path.join(drive, "broken.png"), "w").write("not really a png")
m.fetch()
got = sorted(os.listdir(dest))
check(got == ["IMG_1-1.jpg", "IMG_1.jpg", "Screenshot.jpg", "broken.png", "photo.JPEG"]
      and open(os.path.join(dest, "IMG_1.jpg")).read() == "already here",
      "logo-inbox: pictures into To_name, a PNG made JPEG, a name already there kept (IMG_1-1)")
check(os.listdir(drive) == ["notes.txt"], "logo-inbox: moved out of Drive (the folder empties itself), not the rest")
check(os.listdir(m.STAGE) == [], "logo-inbox: an unreadable picture moved as it is (seen, not fetched again)")
check(len(told) == 1 and sorted(told[0]) == ["IMG_1-1.jpg", "Screenshot.jpg", "broken.png", "photo.JPEG"],
      "logo-inbox: one notification, with what came in")
open(os.path.join(d, "offline"), "w").close()
make("later.jpg")
m.fetch()
check(os.listdir(drive) == ["later.jpg", "notes.txt"] or sorted(os.listdir(drive)) == ["later.jpg", "notes.txt"],
      "logo-inbox offline: nothing moved, the picture waits in Drive")
check(len(told) == 1, "logo-inbox offline: no notification")
os.remove(os.path.join(d, "offline"))
m.fetch()
check(os.path.exists(os.path.join(dest, "later.jpg")) and len(told) == 2, "logo-inbox: back online, it comes in")

# logo-inbox name: Claude's answer stood in for; names cleaned, never taken twice,
# reviewed one by one, then moved to logos-in (a PNG as JPEG)
import builtins, glob
for f in os.listdir(dest):
    os.remove(os.path.join(dest, f))
make("IMG_7.jpg"); make("shot.png"); make("third.jpg")
for f in ("IMG_7.jpg", "shot.png", "third.jpg"):
    os.replace(os.path.join(drive, f), os.path.join(dest, f))
os.makedirs(m.LOGO_DIR); open(os.path.join(m.LOGO_DIR, "NeonCity.txt"), "w").close()
check(m.clean("neon city - night!") == "NeonCityNight" and m.clean("") == "", "logo-inbox name: names made CamelCase, letters and digits only")
m.ready = lambda: "no fetch in this test"
m.shutil.which = lambda c: "/usr/bin/" + c        # claude "installed"
answers = {"IMG_7.jpg": "Neon City", "shot.png": "Neon City", "third.jpg": "Quiet Lake"}
def fake_claude(part, model):
    return {p: answers[shown_names[p]] for p in part}, 0.0
real_previews = m.previews
shown_names = {}
def keep_previews(files, tmp):
    out = real_previews(files, tmp); shown_names.update(out); return out
m.previews, m.ask_claude = keep_previews, fake_claude
m.sys.stdin.isatty = lambda: True
replies = iter(["r", "", "Misty Pier", "s"])   # one by one: keep, rename, skip
builtins.input = lambda prompt="": next(replies)
m.name_cmd([])
got = sorted(os.listdir(m.IN_DIR))
check(got == ["MistyPier.jpg", "NeonCity2.jpg"], f"logo-inbox name: a taken name gets a number, renamed, a PNG as JPEG ({got})")
check(os.listdir(dest) == ["third.jpg"], "logo-inbox name: a skipped picture stays in To_name")

# duplicates: a picture you already have is skipped (to the Trash), from Drive or in To_name
m.ready = lambda: None
for f in os.listdir(dest):
    os.remove(os.path.join(dest, f))
os.makedirs(m.DONE_DIR, exist_ok=True)
make("have.jpg"); os.replace(os.path.join(drive, "have.jpg"), os.path.join(m.DONE_DIR, "OldFavourite.jpg"))
shutil.copy(os.path.join(m.DONE_DIR, "OldFavourite.jpg"), os.path.join(drive, "123456.jpg"))   # the same, renamed
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "lavfi", "-i", "testsrc2=s=80x60", "-frames:v", "1",
                os.path.join(drive, "new.jpg")], check=True)
shutil.copy(os.path.join(drive, "new.jpg"), os.path.join(drive, "new-again.jpg"))            # sent twice
told.clear()
m.fetch()
check(sorted(os.listdir(dest)) == ["new-again.jpg"] or sorted(os.listdir(dest)) == ["new.jpg"],
      f"logo-inbox: a picture you already have is skipped, and one sent twice comes once ({sorted(os.listdir(dest))})")
check(len(told) == 1 and len(told[0]) == 1, "logo-inbox: the notification counts only the new one")
shutil.copy(os.path.join(m.DONE_DIR, "OldFavourite.jpg"), os.path.join(dest, "copy-by-hand.jpg"))
asked = []
m.ask_claude = lambda part, model: (asked.extend(part), ({p: "Fresh One" for p in part}, 0.0))[1]
m.sys.stdin.isatty = lambda: False
m.name_cmd(["--yes"])
check(len(asked) == 1 and not os.path.exists(os.path.join(dest, "copy-by-hand.jpg")),
      "logo-inbox name: a copy of a photo you have is skipped, not named again")

import shutil
shutil.rmtree(d)
