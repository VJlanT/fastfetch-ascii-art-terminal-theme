# Photos, logos and wallpapers

How a photo becomes a terminal logo and a desktop wallpaper, and how to look through, remove and tune them.

[← back to the README](../README.md)

## Adding photos

| What | How |
|---|---|
| Add a logo and its wallpaper | Put a `.jpg` / `.jpeg`, or an animated `.gif`, in `~/Pictures/logos-in`. A few seconds later the photo moves to `done/`, its logo joins the terminal rotation and its wallpaper the desktop slideshow. |
| Replace one | Drop a new photo with the same name: the logo and the wallpaper follow it; the old photo is kept as `done/NAME-1.jpg`. |
| Convert a photo by hand | `~/.local/lib/living-ascii/logo-convert photo.jpg` |
| Fix logos that are too tall or have empty borders | `~/.local/lib/living-ascii/logo-convert --refit --dry-run` to see, `--refit` to do it |

An animated GIF gives a still logo and a still wallpaper from its middle frame (the
first one is often blank), and **plays as ASCII** on the living wallpaper: every frame
redrawn as characters, at the GIF's own speed, in a loop. Every effect and colour mode
works on it as on a photo.

Photos that cannot be read go to `~/Pictures/logos-in/failed`.

The folders named here are the defaults: another one with `liv settings set photos_in FOLDER`
(and `wallpapers_dir`), its photos going along; see `liv settings`.
Watcher logs: `journalctl --user -u logo-convert.service -u logo-wallpapers.service`.

## Browsing

Two browsers, one per side, with the same keys. Both show the pictures inside the
terminal: `liv browse --logos` the terminal logos, `liv browse` the desktop wallpapers,
including those kept on the desktop after their logo left the terminal.

| | `liv browse --logos` | `liv browse` |
|---|---|---|
| Goes through | the terminal logos | the desktop wallpapers |
| Shows | the logo as text | the wallpaper as the whole screen |
| Other views | `c` compare, `o` original photo | `c` compare, `o` original photo |
| Start at a given one | `liv browse --logos 'OnizukaSmokeB&W'` | `liv browse 'OnizukaSmokeB&W'` |
| Only the newest | `--since 2h`, `--last 5` | `--since 2h`, `--last 5` |
| Only the desktop-only ones | | `--desktop-only` |

`--since` takes `30m`, `2h`, `3d`, `2w`, `today`, `yesterday`, `monday`, `2026-12-01` or
`"2026-12-13 14:00"`; with `--since` or `--last` the newest come first. They combine.
A name opens the browser on that image; `n` / `p` then go on through the others. Part
of the name is enough (`liv browse --logos oniz`), in any case; if several match, they are
listed. Quote names with `&`, `?` or spaces. It combines with the options:
`liv browse --desktop-only albafica`.

| Key | In both browsers |
|---|---|
| Enter or `n` | next |
| `p` | previous |
| `c` | compare: the terminal logo beside the desktop wallpaper (as the whole screen, real proportions); press again to go back. Stays on while you move. |
| `o` | the original photo it was made from (press again to go back). Stays on while you move; every other key still works. |
| `w` | put its wallpaper on the desktop now (starts the slideshow if it is off) |
| `d` | remove from this side: the terminal in `liv browse --logos`, the desktop in `liv browse` |
| `b` | remove from both |
| `r` | (`liv browse`) put it back in the terminal |
| `q` | quit |

The same views outside the browsers, for any name:

| Command | Shows |
|---|---|
| `liv logo compare NAME` | the terminal logo beside the desktop wallpaper |
| `liv logo compare NAME --desktop` | the desktop wallpaper alone |
| `liv logo compare NAME --photo` | the original photo |

The pictures are shown directly in Konsole, kitty, WezTerm and Ghostty; elsewhere
through `chafa` if installed, else in a picture viewer.

## Removing

| Remove | Command | Default without NAME |
|---|---|---|
| the terminal logo only (the wallpaper stays) | `liv remove --terminal [NAME]` | the logo of this terminal |
| the wallpaper only (the terminal logo stays) | `liv remove --desktop [NAME]` | the wallpaper on screen, as Plasma shows it |
| both | `liv remove [NAME]` | the image shown in this terminal and on the desktop; if they differ, it asks which |

| Bring back | Command |
|---|---|
| the last removal, whatever the command | `liv undo` |
| a logo (and its wallpaper) | `liv restore NAME` (`liv restore` alone lists them) |
| a wallpaper only | `liv restore NAME` |
| a terminal logo, while browsing the wallpapers | `r` in `liv browse` |

Removed files go to the Trash. A photo stays in `done/` while the terminal or the
desktop still uses it, and goes to the Trash once neither does. A new photo with the
name of a removed image shows it again everywhere.

## Settings

All optional, in `~/.config/logo-convert.conf`:
```
max_rows = 45                    # tallest terminal logo, in rows
trim = yes                       # remove empty borders
keep = KurapikaHand, PiccoloMoon # logos --refit must never change
wallpaper_size = 1920x1080       # your screen
wallpaper_cols = auto            # detail of the wallpapers: by format, or one number for all
wallpaper_cols_wide = 300        # the columns of each format (see Wallpaper formats)
wallpaper_cols_landscape = 250
wallpaper_cols_square = 200
wallpaper_cols_portrait = 150
wallpaper_fill = 0.85            # how much of the screen the art covers
wallpaper_font = CaskaydiaMono Nerd Font Mono
```
After changing a `wallpaper_*` line, run `~/.local/lib/living-ascii/logo-wallpapers --all` to redraw them.

## Wallpaper formats

A wallpaper has as many columns as its format allows: the characters should show
without hiding the image. A wide picture fills the screen's width and has room for
many; a tall one is limited by the screen's height, so more columns would only make
its characters tiny. The format is the picture's height ÷ width once its empty
borders are removed:

| Format | Height ÷ width | Columns | Example |
|---|---|---|---|
| wide | under 0.65 (16:9 and wider) | 300 | LookSignalis |
| landscape | 0.65 to 0.9 (3:2, 4:3) | 250 | CapSounion |
| square | 0.9 to 1.12 | 200 | MontanaPalmers |
| portrait | 1.12 and taller (4:5 up to a phone) | 150 | AriesNoShion |

`~/.local/lib/living-ascii/logo-wallpapers --formats` lists every wallpaper by format. To try other sizes on
the real desktop, draw test pictures into a folder and use [test mode](living-wallpaper.md#test-mode).
