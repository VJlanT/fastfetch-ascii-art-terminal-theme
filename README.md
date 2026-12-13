# fish-photo-logo-theme

Every time you open a fish terminal, a coloured ASCII logo made from one of your
photos is shown, and the prompt, the commands you type and their output take the
colours of that logo.

Drop a `.jpg` into `~/Pictures/logos-in` and it is turned into a logo automatically.

![Konsole with a synthwave logo, and the prompt, ls, grep and git in the logo's colours](docs/screenshot.png)

<sub>The picture in the screenshot is original, drawn by `docs/make-demo-image.py`.</sub>

## Install

```sh
git clone https://github.com/VJlanT/fish-photo-logo-theme.git ~/fish-photo-logo-theme
cd ~/fish-photo-logo-theme
./install.sh            # add --konsole to make Konsole start fish
```

Needs: `fish`, `fastfetch`, `python3`, `ffmpeg`.
Recommended: `starship` (prompt colours), `eza` (`ls` colours), `gio` (Trash for `logo-drop`).
On Arch / CachyOS: `sudo pacman -S --needed fish fastfetch python ffmpeg starship eza`

The installer links the files to this folder, so `git pull` updates them.
Use `./install.sh --copy` to copy them instead. It is safe to run again; any file it
replaces is moved to `~/.local/share/fish-photo-logo-theme/backups/<date>/`.

Open a new terminal after installing.

## Use

| What | How |
|---|---|
| Add a logo | Put a `.jpg` / `.jpeg` in `~/Pictures/logos-in`. A few seconds later the photo moves to `done/` and its logo joins the rotation. |
| Name of the logo on screen | `logo-name` |
| Next / previous logo | `logo-next`, `logo-prev` |
| Look through all logos | `logo-browse` (Enter = next, `d` = remove, `q` = quit) |
| Remove the logo on screen | `logo-drop` (logo and photo go to the Trash) |
| Undo the last removal | `logo-undo` |
| Bring back any removed logo | `logo-restore NAME` (`logo-restore` alone lists them) |
| Convert a photo by hand | `logo-convert photo.jpg` |

Photos that cannot be read go to `~/Pictures/logos-in/failed`.
Watcher log: `journalctl --user -u logo-convert.service`.

## How it works

- **Converter** (`bin/logo-convert`): 80 columns wide, rows = 80 × height ÷ width ÷ 2.
  One pixel at the centre of each cell picks a character from a 70-character ramp
  (dark = space, bright = `$`) with contrast 1.10, and gives it that pixel's colour.
  It waits until a photo is completely copied (it checks the JPEG structure) before reading it.
- **Watcher** (`systemd/logo-convert.path`): runs the converter when the folder changes.
- **Greeting** (`fish/photo-logo-theme.fish`): shows the next logo with fastfetch, centred.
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
