# How it works

[← back to the README](../README.md)

- **Converter** (`bin/logo-convert`): 80 columns wide, rows = 80 × height ÷ width ÷ 2.
  One pixel at the centre of each cell picks a character from a 70-character ramp
  (dark = space, bright = `$`) with contrast 1.10, and gives it that pixel's colour.
  It waits until a photo is completely copied (it checks the JPEG structure) before reading it.
- **Automatic fitting**: a photo that fits and has no empty border gives exactly the
  logo above. Otherwise:
  - empty rows at the top and bottom (dark areas that only print spaces) are removed;
  - a thin strip cut off from the subject by empty space above or below it (a phone's
    home bar, a credit line, a page number) does not count as content;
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
- **Wallpapers** (`bin/logo-wallpapers`): the same conversion from the photo in
  `done/`, with the columns of its format (the empty borders are found at 150 columns,
  so the crop is the same at any size), empty borders removed, drawn with pycairo, centred on black. A logo
  without its photo is drawn as it is. Only the logo's colours are used (the smooth
  edges of the letters fade into black).
- **Slideshow** (`bin/wall`, `systemd/wall.timer`): a timer checks every minute and sets
  the next picture through Plasma's scripting interface (`qdbus6`). Its state is in
  `~/.local/state/logo-wall/`.
- **Living wallpaper** (`plasma/living-ascii`): a Plasma 6 wallpaper plugin. Its shader
  (`contents/shaders/ascii.frag`, compiled with `plasma/build-shader.sh`) runs the
  converter on the GPU for every frame: centre pixel, contrast, ramp, colour, drawn
  from an atlas of the ramp's characters in the wallpaper font. That is what makes
  transitions, resolution changes and colour modes cheap. `logo-wallpapers` gives it,
  for each wallpaper, the photo cropped as the PNG and a description (sizes, place
  on the screen, 3 colours) in `~/.local/share/fastfetch-ascii-art-terminal-theme/live/`;
  `wall` hands the picture to show to the plugin through Plasma's scripting interface.
  The effects are in the shader too, except the cursor's prompt line (QML text) and
  the sound level of the music pulse (`wall audio`, polled on 127.0.0.1).
- **Animated GIFs**: `logo-wallpapers` puts all the frames, cropped like the still,
  in one picture (`live/NAME.frames.jpg`, a grid of frames), with how long each one
  stays. The shader reads the current frame's square of the grid, so a GIF costs no
  more than a photo per frame. The grid is kept under 16 million pixels (about 64 MB of
  graphics memory); a long GIF keeps every 2nd or 3rd frame, the time stays the same.
- **Sidebar** (`panel/wall-panel.qml`): a QML window docked on the left with
  layer-shell, run by `qml6`. It reads and changes everything through `wall`
  (`wall json`, `wall fx`, `wall preview`), so it has no state of its own.
- **Browsers** (`fish/functions/logo-browse.fish`, `bin/wall-browse`) and **comparison**
  (`bin/logo-compare`): the picture is drawn with pycairo, sized to the terminal window,
  and sent with the kitty image protocol.
- **Removal** (`bin/art-drop`, behind `liv remove --terminal`, `liv remove --desktop` and `liv remove`): which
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
| Photos | `~/Pictures/logos-in/done/` (by default: `liv settings`) |
| Wallpapers | `~/Pictures/logo-wallpapers/*.png` (by default: `liv settings`) |
| Living wallpaper data | `~/.local/share/fastfetch-ascii-art-terminal-theme/live/` (with the extended pictures, `NAME.ext.*`, and the puddles, `NAME.puddle.*`) |
| Extending pictures: environment and models | `~/.local/share/living-ascii/` and `~/.rembg/models/` (`liv extend setup`, about 1.1 GB) |
| Living wallpaper settings | Plasma's (`liv set`, the sidebar, or the desktop's wallpaper settings) |
| Saved configurations | `~/.config/logo-wall-presets.json` |
| The sidebar's open section | `~/.config/wall-panel.conf` |
| Settings | `~/.config/logo-convert.conf` |
| Removed logos, wallpapers and photos | the Trash |
| Pictures from the phone | the inbox chosen with `liv inbox setup` (a cloud folder, or a folder here) → `~/Downloads/To_name` (`liv inbox status`) |
| Settings of this computer | `~/.config/logo-convert.conf` (`liv settings`: folders, terminal, font, inbox) |

## Tests

```sh
./tests/test.sh
```

They use generated test images and only `zz-t-*` file names, and clean up after
themselves. The `wall` tests never touch your desktop; the sidebar test opens the
sidebar for a few seconds without taking the keyboard, against a stand-in `wall`. The
last part, the smoothness of the living wallpaper (`tests/smooth.py`, a few minutes),
plays it on an invisible screen: see [Smooth, always](living-wallpaper.md#smooth-always).
