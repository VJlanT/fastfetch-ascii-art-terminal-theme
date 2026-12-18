# living-ascii

**Turn your photos into coloured ASCII art, alive on your KDE Plasma desktop and in
your terminal.**

Drop a photo (or an animated GIF) into `~/Pictures/logos-in`, or send it from your
phone, and it becomes:

- **a living wallpaper**: the picture redrawn as coloured characters, live, with
  transitions and effects (breathing, drift, ripples, sunlight with the hours, dust,
  fireflies, a trail behind the pointer, music pulse...), dark frames melting into the black, a new random mix at each picture
  (vivid, balanced, focus for working, night, or by the hour; in colour or black and
  white) or one you keep, and GIFs that play as ASCII. Nothing pops: every change
  eases in, checked by an automatic smoothness test;
- **a sidebar** (`Meta+Shift+W`) to control it all with a few keys, with a real terminal
  at its bottom;
- **`liv`**: the same from the terminal, in a letter or two;
- **a terminal logo**: an 80-column ASCII art logo shown by fastfetch in every new fish
  terminal, with the Starship prompt, `ls` (eza), `grep` and `git` in its colours.

Everything is converted locally (image to ASCII, like online ASCII art generators).
Made on CachyOS / Arch Linux with KDE Plasma 6 (Wayland), fish and Konsole; the terminal
part works with any truecolor terminal.

![Konsole with a synthwave ASCII art logo, system information beside it, and the prompt, ls, grep and git, all in the logo's colours](docs/screenshot.png)

<sub>The picture in the screenshot is original, drawn by `docs/make-demo-image.py`.</sub>

## Install

```sh
git clone https://github.com/VJlanT/living-ascii.git ~/living-ascii
cd ~/living-ascii
./install.sh            # add --konsole to make Konsole start fish
```

Needs: `fish`, `fastfetch`, `python3`, `ffmpeg`.
Recommended: `starship` (prompt colours), `eza` (`ls` colours), `gio` (Trash for removed
logos), `python-cairo` (desktop wallpapers), `qmltermwidget` (the sidebar's terminal).
On Arch / CachyOS:
`sudo pacman -S --needed fish fastfetch python ffmpeg starship eza python-cairo qmltermwidget`

The installer links the files to this folder, so `git pull` updates them
(`./install.sh --copy` copies them instead). It is safe to run again; any file it
replaces is moved to `~/.local/share/fastfetch-ascii-art-terminal-theme/backups/<date>/`.
It also sets the sidebar's shortcuts, `Meta+Shift+W` and `Meta+Ctrl+W` (`--no-keys`: not).
Open a new terminal after installing, then start the desktop: `liv slideshow on`, `liv live on`.

## Every day

Put photos in `~/Pictures/logos-in`: a few seconds later each one is a terminal logo and
a desktop wallpaper. Then:

| | |
|---|---|
| `Meta+Shift+W` | open / close the sidebar: the wallpaper, its look, every effect by family, actions, and a terminal; `/` finds anything, `h` says what a line does |
| `Meta+Ctrl+W` | back into the open sidebar from another window |
| `liv n` / `liv p` | next / previous wallpaper |
| `liv r` | a new random mix of effects, faded in (one at each picture while `liv mix on`) |
| `liv config keep` | keep the mix on now for every picture (`liv config off`: a new one each time again) |
| `liv set fireflies on` | any effect on or off (`trail`, `dust`, `dark-edges dark`...; `liv set` lists them) |
| `liv set extend on` | narrow pictures shown extended: their background continued, fading into the black (`liv extend setup` first) |
| `liv set puddle on` | a puddle of colour around each picture: its edge colours running a little way into the black |
| `liv set unfold on` | now and then the picture switches to its extended look, with a transition, and later back |
| `liv stop` / `liv start` | a black screen with nothing running / everything back as it was |
| `liv hw` / `liv sw` | hide every window (only the picture) / show them all again |
| `liv inbox` | name the pictures sent from your phone |
| `liv browse` | look through the wallpapers (`--logos`: the terminal logos) |
| `liv help` | every command (`liv help COMMAND`: one of them) |

In the sidebar, `?` lists its keys; its last section, *help*, lists every command.

## Documentation

- [The sidebar](docs/sidebar.md): its sections and keys, the terminal and its looks, errors, performance
- [The living wallpaper](docs/living-wallpaper.md): effects, dark edges, extended pictures, puddles of colour, the random mix and its modes, how it stays smooth, saved configurations, test mode, GIFs
- [Photos, logos and wallpapers](docs/terminal-logos.md): adding photos, browsing, removing, settings, wallpaper formats
- [From your phone](docs/phone-inbox.md): sending pictures through Google Drive, naming them
- [Commands](docs/commands.md): every `liv` command, in full
- [How it works](docs/how-it-works.md): what each part does, where things are, tests

## Uninstall

```sh
./uninstall.sh
```

Your previous wallpaper is put back, and the Living ASCII plugin, the sidebar and its
shortcuts are removed. Logos, photos, wallpapers and backups are kept, and so are your
settings (saved configurations, sidebar settings); `./uninstall.sh --purge` removes those
too, never your images.

## License

MIT, see [LICENSE](LICENSE).
