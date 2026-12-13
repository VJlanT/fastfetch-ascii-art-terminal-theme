# fastfetch-ascii-art-terminal-theme

**Turn your photos into coloured ASCII art fastfetch logos, and theme your whole
terminal with the colours of the picture.**

Every time you open a fish shell terminal, a coloured ASCII art logo made from one
of your images is shown with fastfetch. The Starship prompt, the commands you type,
and the output of `ls` (eza), `grep` and `git` all use the colours of that logo,
so each new terminal gets a matching colour scheme.

Drop a `.jpg` into `~/Pictures/logos-in` and it is converted to 80-column coloured
ASCII art automatically (image to ASCII, like online ASCII art generators, but local).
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
Recommended: `starship` (prompt colours), `eza` (`ls` colours), `gio` (Trash for `logo-drop`).
On Arch / CachyOS: `sudo pacman -S --needed fish fastfetch python ffmpeg starship eza`

The installer links the files to this folder, so `git pull` updates them.
Use `./install.sh --copy` to copy them instead. It is safe to run again; any file it
replaces is moved to `~/.local/share/fastfetch-ascii-art-terminal-theme/backups/<date>/`.

Open a new terminal after installing.

## Use

| What | How |
|---|---|
| Add a logo | Put a `.jpg` / `.jpeg` in `~/Pictures/logos-in`. A few seconds later the photo moves to `done/` and its logo joins the rotation. |
| Name of the logo on screen | `logo-name` |
| Next / previous logo | `logo-next`, `logo-prev` |
| Look through all logos | `logo-browse` (Enter = next, `d` = remove, `q` = quit) |
| Look through the newest logos | `logo-browse --since 2h` (also `30m`, `3d`, `2w`, `yesterday`, `2026-12-01`), `logo-browse --last 5` |
| Remove a logo from the terminal only (its wallpaper stays) | `logo-drop [NAME]` (default: the logo of this terminal) |
| Remove from the terminal and the desktop | `drop-both [NAME]` (no name: asks if this terminal and the desktop show different images) |
| Undo the last removal (any kind) | `logo-undo` |
| Bring back any removed logo | `logo-restore NAME` (`logo-restore` alone lists them) |
| Convert a photo by hand | `logo-convert photo.jpg` |
| Desktop wallpapers of the logos | automatic, in `~/Pictures/logo-wallpapers` (see below) |
| Fix logos that are too tall or have empty borders | `logo-convert --refit --dry-run` to see, `logo-convert --refit` to do it |

Photos that cannot be read go to `~/Pictures/logos-in/failed`.
Watcher log: `journalctl --user -u logo-convert.service`.

## Desktop wallpapers

Every logo is also drawn as a 1920x1080 picture, coloured ASCII art on black, in
`~/Pictures/logo-wallpapers`. A screen has more room than a terminal, so it is drawn
again from the logo's photo at 150 columns (finer detail, smaller font), empty borders
removed; a logo without its photo in `done/` is drawn as it is. The folder follows the logos by itself: new logos get a
picture, removed logos lose theirs. To use them as a changing wallpaper in KDE Plasma:
right-click the desktop, **Desktop and Wallpaper**, **Wallpaper type: Slideshow**,
**Add Folder** `~/Pictures/logo-wallpapers`, pick the interval and random order.

Size, font and how much of the screen the art covers, in `~/.config/logo-convert.conf`:
```
wallpaper_size = 2560x1440
wallpaper_font = CaskaydiaMono Nerd Font Mono
wallpaper_fill = 0.85
wallpaper_cols = 150
```
then run `logo-wallpapers --all` to redraw them. Needs pycairo (`python-cairo` on Arch).

### Controlling the desktop: `wall`

Terminal logos use the `logo-*` commands; the desktop uses `wall` and a word.

| What | How |
|---|---|
| Status (picture on screen, next change) | `wall` |
| Start / stop (your old wallpaper comes back) | `wall on 10m` / `wall off` |
| Next / previous picture | `wall next` / `wall prev` |
| A given picture (part of the name is enough) | `wall set piccolo` |
| The logo shown in the terminal | `wall shell` |
| Name / list | `wall name` / `wall list` |
| How often | `wall every 30m` (m, h, d) |
| Keep this one / change again | `wall pause` / `wall resume` |
| Order | `wall order random` / `wall order name` |
| Remove a wallpaper only (the terminal logo stays) | `wall drop [NAME]` (default: the one on screen) |
| Bring a wallpaper back | `wall restore NAME` |

Tab completes the words and the picture names. Removed files go to the Trash; the
photo is kept while the terminal or the desktop still uses it. `wall` replaces Plasma's own
slideshow while it is on, and `wall off` puts back whatever you had before.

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

  Change the limit in `~/.config/logo-convert.conf`:
  ```
  max_rows = 45   # tallest logo, in rows
  trim = yes      # remove empty borders
  keep = KurapikaHand, PiccoloMoon   # logos --refit must never change
  ```
  Narrowing suits big solid shapes; fine line art can lose detail when it gets
  narrower, so put those logos in `keep` (or restore them from the backup).
  `logo-convert --refit` applies the same rules to logos you already have: a logo that
  fits only loses its empty rows (everything else stays character for character), and
  only too-tall logos are redrawn from their photo in `done/`. Replaced logos are saved
  in `~/.local/share/fastfetch-ascii-art-terminal-theme/refit-backup/`.
- **Watcher** (`systemd/logo-convert.path`): runs the converter when the folder changes.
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
| Removed logos | the Trash |

## Tests

```sh
./tests/test.sh
```

They use generated test images and only `zz-t-*` file names, and clean up after themselves.

## Uninstall

```sh
./uninstall.sh
```

Logos, photos and backups are kept.

## License

MIT, see [LICENSE](LICENSE).
