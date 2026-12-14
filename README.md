# fastfetch-ascii-art-terminal-theme

**Turn your photos into coloured ASCII art fastfetch logos, and theme your whole
terminal with the colours of the picture.**

Every time you open a fish shell terminal, a coloured ASCII art logo made from one
of your images is shown with fastfetch. The Starship prompt, the commands you type,
and the output of `ls` (eza), `grep` and `git` all use the colours of that logo,
so each new terminal gets a matching colour scheme.

Drop a `.jpg` into `~/Pictures/logos-in` and it is converted to 80-column coloured
ASCII art automatically (image to ASCII, like online ASCII art generators, but local).
Each photo also becomes a finer 150-column ASCII art wallpaper for a desktop slideshow,
controlled from the shell with `wall`.
Works on Linux with fish, fastfetch, Konsole or any truecolor terminal, and was made
on CachyOS / Arch Linux with KDE Plasma.

![Konsole with a synthwave ASCII art logo, system information beside it, and the prompt, ls, grep and git, all in the logo's colours](docs/screenshot.png)

<sub>The picture in the screenshot is original, drawn by `docs/make-demo-image.py`.</sub>

## Install

```sh
git clone https://github.com/VJlanT/fastfetch-ascii-art-terminal-theme.git ~/fastfetch-ascii-art-terminal-theme
cd ~/fastfetch-ascii-art-terminal-theme
./install.sh            # add --konsole to make Konsole start fish
```

Needs: `fish`, `fastfetch`, `python3`, `ffmpeg`.
Recommended: `starship` (prompt colours), `eza` (`ls` colours), `gio` (Trash for removed
logos), `python-cairo` (desktop wallpapers).
On Arch / CachyOS: `sudo pacman -S --needed fish fastfetch python ffmpeg starship eza python-cairo`

The installer links the files to this folder, so `git pull` updates them.
Use `./install.sh --copy` to copy them instead. It is safe to run again; any file it
replaces is moved to `~/.local/share/fastfetch-ascii-art-terminal-theme/backups/<date>/`.

Open a new terminal after installing.

## Use

One photo gives two things: an 80-column **logo** in the terminal, and a 150-column
**wallpaper** for the desktop. Terminal commands start with `logo-`, desktop commands
with `wall`, so the two never get mixed up. Tab completes commands and names.

### Adding photos

| What | How |
|---|---|
| Add a logo and its wallpaper | Put a `.jpg` / `.jpeg` in `~/Pictures/logos-in`. A few seconds later the photo moves to `done/`, its logo joins the terminal rotation and its wallpaper the desktop slideshow. |
| Replace one | Drop a new photo with the same name: the logo and the wallpaper follow it; the old photo is kept as `done/NAME-1.jpg`. |
| Convert a photo by hand | `logo-convert photo.jpg` |
| Fix logos that are too tall or have empty borders | `logo-convert --refit --dry-run` to see, `logo-convert --refit` to do it |

Photos that cannot be read go to `~/Pictures/logos-in/failed`.
Watcher logs: `journalctl --user -u logo-convert.service -u logo-wallpapers.service`.

### Terminal: `logo-*`

| What | How |
|---|---|
| Name of the logo in this terminal | `logo-name` |
| Next / previous logo | `logo-next`, `logo-prev` |
| Look through all logos | `logo-browse`, then: Enter or `n` = next, `p` = previous, `c` = compare, `w` = show its wallpaper on the desktop, `d` = remove from the terminal, `b` = remove from both, `q` = quit |
| Compare the two versions | `c` in `logo-browse` (again to go back), or `logo-compare NAME`: the terminal logo beside the desktop wallpaper, as the whole screen, inside the terminal. Works in Konsole, kitty, WezTerm, Ghostty; elsewhere with `chafa` or in a picture viewer. |
| Look through the newest logos | `logo-browse --since 2h` (also `30m`, `3d`, `2w`, `yesterday`, `2026-12-01`), `logo-browse --last 5` |

### Desktop: `wall`

Start the slideshow once with `wall on`; it then changes picture by itself.

| What | How |
|---|---|
| Status (picture on screen, next change) | `wall` |
| Start / stop (`wall off` puts back the wallpaper you had before) | `wall on` or `wall on 10m` / `wall off` |
| Next / previous picture | `wall next` / `wall prev` |
| A given picture (part of the name is enough) | `wall set piccolo` |
| The logo of this terminal | `wall shell` |
| Name / list (`*` = on screen) | `wall name` / `wall list` |
| How often | `wall every 30m` (m, h, d; at least 1m) |
| Keep this one / change again | `wall pause` / `wall resume` |
| Order | `wall order random` (each picture once before any repeats) / `wall order name` |
| Look through the wallpapers in the terminal | `wall browse`: same keys as `logo-browse`, plus `r` = put it back in the terminal; `d` removes from the desktop only. `--desktop-only` shows only the wallpapers no longer in the terminal; `--since` and `--last` work as in `logo-browse` |
| All the commands | `wall help` |

The pictures are in `~/Pictures/logo-wallpapers`, so they also work with Plasma's own
slideshow (right-click the desktop, **Desktop and Wallpaper**, **Slideshow**, add the
folder) if you prefer it to `wall`; don't use both at once.

### Removing

| Remove | Command | Default without NAME |
|---|---|---|
| the terminal logo only (the wallpaper stays) | `logo-drop [NAME]` | the logo of this terminal |
| the wallpaper only (the terminal logo stays) | `wall drop [NAME]` | the wallpaper on screen, as Plasma shows it |
| both | `drop-both [NAME]` | the image shown in this terminal and on the desktop; if they differ, it asks which |

| Bring back | Command |
|---|---|
| the last removal, whatever the command | `logo-undo` |
| a logo (and its wallpaper) | `logo-restore NAME` (`logo-restore` alone lists them) |
| a wallpaper only | `wall restore NAME` |

Removed files go to the Trash. A photo stays in `done/` while the terminal or the
desktop still uses it, and goes to the Trash once neither does. A new photo with the
name of a removed image shows it again everywhere.

### Settings

All optional, in `~/.config/logo-convert.conf`:
```
max_rows = 45                    # tallest terminal logo, in rows
trim = yes                       # remove empty borders
keep = KurapikaHand, PiccoloMoon # logos --refit must never change
wallpaper_size = 1920x1080       # your screen
wallpaper_cols = 150             # detail of the wallpapers
wallpaper_fill = 0.85            # how much of the screen the art covers
wallpaper_font = CaskaydiaMono Nerd Font Mono
```
After changing a `wallpaper_*` line, run `logo-wallpapers --all` to redraw them.

## How it works

- **Converter** (`bin/logo-convert`): 80 columns wide, rows = 80 × height ÷ width ÷ 2.
  One pixel at the centre of each cell picks a character from a 70-character ramp
  (dark = space, bright = `$`) with contrast 1.10, and gives it that pixel's colour.
  It waits until a photo is completely copied (it checks the JPEG structure) before reading it.
- **Automatic fitting**: a photo that fits and has no empty border gives exactly the
  logo above. Otherwise:
  - empty rows at the top and bottom (dark areas that only print spaces) are removed;
  - a logo taller than 45 rows has its empty borders cropped from the photo and is
    made narrower until it fits, keeping its proportions.

  The limit is `max_rows` in the settings.
  Narrowing suits big solid shapes; fine line art can lose detail when it gets
  narrower, so put those logos in `keep` (or restore them from the backup).
  `logo-convert --refit` applies the same rules to logos you already have: a logo that
  fits only loses its empty rows (everything else stays character for character), and
  only too-tall logos are redrawn from their photo in `done/`. Replaced logos are saved
  in `~/.local/share/fastfetch-ascii-art-terminal-theme/refit-backup/`.
- **Watchers** (`systemd/logo-convert.path`, `systemd/logo-wallpapers.path`): run the
  converter when a photo arrives, and redraw the wallpapers when the logos change. The
  photo reaches `done/` before its logo is written, so the wallpaper is drawn from it.
- **Wallpapers** (`bin/logo-wallpapers`): the same conversion at 150 columns from the
  photo in `done/`, empty borders removed, drawn with pycairo, centred on black. A logo
  without its photo is drawn as it is. Only the logo's colours are used (the smooth
  edges of the letters fade into black).
- **Slideshow** (`bin/wall`, `systemd/wall.timer`): a timer checks every minute and sets
  the next picture through Plasma's scripting interface (`qdbus6`). Its state is in
  `~/.local/state/logo-wall/`.
- **Removal** (`bin/art-drop`, behind `logo-drop`, `wall drop` and `drop-both`): which
  wallpapers are kept without a logo, or removed while the logo stays, is written in
  `~/.local/share/fastfetch-ascii-art-terminal-theme/desktop.json`.
- **Greeting** (`fish/photo-logo-theme.fish`): shows the next logo with fastfetch, with the
  system information (OS, kernel, CPU, memory...) on its right in the logo's colours, centred.
  In a window narrower than both, only the logo is shown. Choose the information lines in
  `fastfetch/config.jsonc`.
- **Colours** (`bin/logo-palette`, `fish/functions/__logo_apply_palette.fish`): the 3
  most common readable colours of the logo are used for the prompt (Starship), typed
  commands, the Tab menu, `ls`/`eza`, `grep`, `git` (status, diff, log, branch...),
  and the terminal's normal text colour.
  No colour outside the logo is used.

## Where things are

| | |
|---|---|
| Logos | `~/.config/fastfetch/logos/*.txt` |
| Photos | `~/Pictures/logos-in/done/` |
| Wallpapers | `~/Pictures/logo-wallpapers/*.png` |
| Settings | `~/.config/logo-convert.conf` |
| Removed logos, wallpapers and photos | the Trash |

## Tests

```sh
./tests/test.sh
```

They use generated test images and only `zz-t-*` file names, and clean up after
themselves. The `wall` tests never touch your desktop.

## Uninstall

```sh
./uninstall.sh
```

Your previous wallpaper is put back. Logos, photos, wallpapers and backups are kept.

## License

MIT, see [LICENSE](LICENSE).
