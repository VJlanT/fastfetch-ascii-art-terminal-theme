# living-ascii

**Turn your photos into coloured ASCII art, alive on your KDE Plasma desktop and in
your terminal.**

Drop a photo (or an animated GIF) into `~/Pictures/logos-in`, or send it from your
phone, and it becomes:

- **a living wallpaper**: the picture redrawn as coloured characters, live, with
  transitions and effects (breathing, drift, ripples, sunlight with the hours, dust,
  music pulse...), a random mix that calms down at night, and GIFs that play as ASCII;
- **a sidebar** (`Meta+Shift+W`) to control it all with a few keys: the picture, the
  slideshow, every effect and colour, saved configurations, tests, and the phone inbox;
- **`liv`**: the same from the terminal, in a letter or two (`liv n` next picture, `liv r`
  a new mix, `liv i` name the phone pictures, `liv ?` all of them);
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
logos), `python-cairo` (desktop wallpapers).
On Arch / CachyOS: `sudo pacman -S --needed fish fastfetch python ffmpeg starship eza python-cairo`

The installer links the files to this folder, so `git pull` updates them.
Use `./install.sh --copy` to copy them instead. It is safe to run again; any file it
replaces is moved to `~/.local/share/fastfetch-ascii-art-terminal-theme/backups/<date>/`.

Open a new terminal after installing.

## Use

One photo gives two things: an 80-column **logo** in the terminal, and a finer
**wallpaper** for the desktop (150 to 300 columns, see [Wallpaper formats](#wallpaper-formats)). Terminal commands start with `logo-`, desktop commands
with `wall`, so the two never get mixed up; [`liv`](#liv-everything-in-a-letter-or-two)
does both in a letter or two. Tab completes commands and names.

**For the desktop, you don't need to type anything.** Open the [sidebar](#sidebar) with
`wall panel` (or the key you give it, `Meta+Shift+W` for instance) and everything is
there: the picture, the slideshow, the living wallpaper's effects and colours, the
random mix, saved configurations, tests. Each change it makes is shown at its bottom as
the short `liv` command that does the same, so the commands below are only for those
who like to type, or for scripts.

### `liv`: everything in a letter or two

`liv` (a fish command) is the short way to type all of it: the desktop, the terminal
logos and the phone inbox. `liv` alone opens or closes the sidebar, `liv ?` lists the
letters, and Tab shows them with what they do. **`liv all`** (or `wall commands`) lists
every command of living-ascii, grouped, with its `liv` letters; in the sidebar, press
`?` twice. The long commands below still work.

| | Desktop | | Terminal logos |
|---|---|---|---|
| `liv n` / `liv p` | next / previous wallpaper | `liv l` | name of the logo here |
| `liv s NAME` | show this one | `liv ln` / `liv lp` | next / previous logo |
| `liv sh` | the terminal's logo on the desktop | `liv b` | browse the logos (`b -s 2h`, `b -l 5`) |
| `liv w` / `liv st` | name on screen / what is on, and when it changes | `liv bw` | browse the wallpapers |
| `liv e 10m` | change every 10 minutes | `liv c [NAME]` | logo and wallpaper side by side |
| `liv z` / `liv g` | stay on this one / go again | **Removing** | |
| `liv o r` / `liv o n` | random order / by name | `liv d [NAME]` | remove a wallpaper (logo stays) |
| `liv on` / `liv off` | slideshow on / off | `liv ld [NAME]` | remove a terminal logo (wallpaper stays) |
| `liv lv on` / `off` | living wallpaper / still pictures | `liv dd [NAME]` | remove both |
| **Effects** | | `liv u` | undo the last removal |
| `liv r` | a new random mix now (`r on`, `r off`, `r calm on`) | `liv rs [NAME]` | bring one back from the Trash |
| `liv f [NAME [VALUE]]` | living wallpaper settings | **Phone** | |
| `liv pr` | saved configurations: `pr s NAME` save, `pr c NAME` check (on now), `pr x` uncheck (back), `pr r` random (`pr r all`: anything), `pr d NAME` delete | `liv i` / `liv is` | name what came from the phone / what waits in Drive |
| `liv t` | test mode (`t on FOLDER`, `t n`, `t p`, `t off`) | | |

`liv -b` works like `liv b`. A word `liv` does not know goes to `wall` as it is
(`liv preset save Calm` = `wall preset save Calm`).

### Adding photos

| What | How |
|---|---|
| Add a logo and its wallpaper | Put a `.jpg` / `.jpeg`, or an animated `.gif`, in `~/Pictures/logos-in`. A few seconds later the photo moves to `done/`, its logo joins the terminal rotation and its wallpaper the desktop slideshow. |
| Replace one | Drop a new photo with the same name: the logo and the wallpaper follow it; the old photo is kept as `done/NAME-1.jpg`. |
| Convert a photo by hand | `logo-convert photo.jpg` |
| Fix logos that are too tall or have empty borders | `logo-convert --refit --dry-run` to see, `logo-convert --refit` to do it |

An animated GIF gives a still logo and a still wallpaper from its middle frame (the
first one is often blank), and **plays as ASCII** on the living wallpaper: every frame
redrawn as characters, at the GIF's own speed, in a loop. Every effect and colour mode
works on it as on a photo.

Photos that cannot be read go to `~/Pictures/logos-in/failed`.
Watcher logs: `journalctl --user -u logo-convert.service -u logo-wallpapers.service`.

### From your phone

Away from the computer, send pictures to a Google Drive folder; the computer brings them
in when it is back online.

On the phone (Android), for a picture in the gallery, the browser or a chat:
**Share → Drive → `logos-inbox` → Upload**. GIFs too.

On the computer, `logo-inbox` looks in that folder at login and every 10 minutes
(`logo-inbox.timer`). It *moves* the pictures into `~/Downloads/To_name`, so the Drive
folder empties itself, and a notification says how many came in: **Name them** opens a
terminal running `logo-inbox name` (below), **Open the folder** shows them. A picture you
already have (the same file as one in `logos-in` or its `done/`) is skipped and goes to
the Trash, so sending one twice does not make two logos. They wait there to be named, then go to `~/Pictures/logos-in` as usual. When
their wallpapers are ready, another notification lists the new ones: **Show them** puts
the first on the desktop and the others next in the slideshow (`wall new`).

To name them, one command does it all:

```sh
logo-inbox name
```

It fetches what is still in Drive, then Claude (the `claude` command of Claude Code,
which can only read small copies of the pictures) looks at everything in `To_name` and
proposes a name for each, in the style of yours (`TonyMontanaSunsetGun`), never one
already used. You check the list: `Enter` takes them all, `r` goes one by one (keep it,
type another name, `s` skip, `o` open the picture), `n` moves nothing. Then they go to
`~/Pictures/logos-in`, and the usual watchers make their logos and wallpapers.
`--yes` skips the questions; `--model sonnet` uses another model. It counts against
your Claude usage (2 pictures took about $0.07 in a test; pictures go 12 at a time, so
the fixed part of each question is shared); the command prints what it used.

Pictures that are not JPEG or GIF (a PNG screenshot, WebP, HEIC) become JPEG on the
way. While the computer is off or offline, nothing is lost: the pictures wait in Drive.

Once, to set it up:

```sh
sudo pacman -S rclone
rclone config create gdrive drive scope=drive    # a Google sign-in page opens
rclone mkdir gdrive:logos-inbox                   # the folder, if it is not there yet
systemctl --user enable --now logo-inbox.timer
logo-inbox status                                 # where it looks, what is waiting
```

`rclone` needs access to your whole Drive to see files the phone uploaded (Google gives
no narrower access for that); it only ever reads and moves the `logos-inbox` folder.
Another folder or drive: `inbox = remote:folder` in `~/.config/logo-convert.conf`
(`inbox_to = …` for another destination).

### Terminal: `logo-*`

| What | How |
|---|---|
| Name of the logo in this terminal | `logo-name` |
| Next / previous logo | `logo-next`, `logo-prev` |
| Look through the logos | `logo-browse [NAME] [--since 2h] [--last 5]` (see [Browsing](#browsing)) |
| Compare one logo's versions, or see its photo | `logo-compare NAME`, `logo-compare NAME --desktop`, `logo-compare NAME --photo` |

### Desktop: `wall`

The [sidebar](#sidebar) does all of this with a few keys; the commands are the same
things, typed. Start the slideshow once (`wall on`, or *slideshow* in the sidebar); it
then changes picture by itself.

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
| Look through the wallpapers | `wall browse [NAME] [--desktop-only] [--since 2h] [--last 5]` (see [Browsing](#browsing)) |
| Living wallpaper on / off (see below) | `wall live on` / `wall live off` |
| Its settings, from the terminal | `wall fx` (all, with their values) / `wall fx speed` (one) / `wall fx transition focus` (change one) |
| A new mix of effects at every picture (see below) | `wall random on` / `wall random now` / `wall random off` |
| Saved configurations (see below) | `wall preset` / `wall preset save NAME` / `wall preset use NAME` / `wall preset check NAME` |
| Test pictures on the desktop, then back (see below) | `wall test on [FOLDER]` / `wall test next` / `wall test off` |
| The sidebar (see below) | `wall panel` (open / close) / `wall panel key Meta+Shift+W` (its shortcut) |
| Every command of living-ascii, in one list | `wall commands` (or `liv all`) |
| The sidebar's actions, typed | `wall inbox` (name the phone pictures) / `wall compare [NAME]` / `wall undo` |
| All the commands | `wall help` |

The pictures are in `~/Pictures/logo-wallpapers`, so they also work with Plasma's own
slideshow (right-click the desktop, **Desktop and Wallpaper**, **Slideshow**, add the
folder) if you prefer it to `wall`; don't use both at once.

### Living wallpaper

`wall live on` (*drawn: live* in the sidebar) swaps the still pictures for **Living ASCII**, a Plasma wallpaper that
draws the same pictures live, character by character, from their photos: the same
characters, colours and place on the screen as the PNG, but they can move. Every
`wall` command keeps working; changing picture plays a transition. `wall live off` goes
back to the still pictures.

| Family | Settings (`wall fx NAME VALUE`) |
|---|---|
| Transitions | `transition` morph, focus, typein, fade, cut · `transition-colour` on/off · `speed` 0.3-3 |
| Reactions | `columns` (0 = as the PNG, by format; same space, bigger or smaller characters) · the effects below, each `on`/`off` with its own settings · `night-dim` on/off |
| Colours | `colour-mode` original, palette, mono, duo, white, boosted · `palette` main (the most used colours) or spread (the 3 farthest apart) · `colour-by-hour` on/off · `cycle` on/off, `cycle-source` picture, synthwave, sunset, ocean, forest, fire, ice, neon, gold, tour (every palette in turn, gliding from one to the next), custom, `cycle-period`, `custom1`-`custom3` #rrggbb · `colour-sweep` on/off |
| Smoothness | `fps` 5-60 (only while something moves; a still picture costs nothing) · `pause-covered` on/off (stops while a maximized or fullscreen window hides the desktop; on at first) · `battery-fps` 0-60 (at most this many on battery, 10 at first; 0: as on mains) |

```sh
wall fx                          # every setting, its value and what it accepts
wall fx cycle-source             # the value of one
wall fx cycle-source sunset      # change it (Tab completes names and values)
wall fx transition fo            # the first letters are enough: focus
wall fx speed 9                  # out of range: kept at the limit (3)
```

Colours stay smooth: in a transition each picture keeps its own colours (the one
leaving in its colours, the one coming in its colours from its first character), and
changing a colour setting (mode, cycled palette, your colours, or the hour with
`colour-by-hour`) glides from the old colours to the new ones in under a second.

Only `boosted` and the cycle palettes other than `picture` use colours that are not in
the picture. The same settings are in the desktop's wallpaper settings (right-click the
desktop, **Desktop and Wallpaper**) and in the sidebar.

#### Effects

All off at first; turn them on with `wall fx NAME on`, in the sidebar (under
*reactions*) or in the desktop's wallpaper settings. They mix freely.

| Effect | What you see | Settings (default) |
|---|---|---|
| `breathe` | The number of columns slowly grows and shrinks: the characters get finer and coarser in the same space | `breathe-min` (110), `breathe-max` (190), `breathe-period` (12 s) |
| `shimmer` | Now and then a character steps a little along the ramp and glints | `shimmer-amount` (0.03) |
| `sweep` | A band of light crosses the picture | `sweep-every` (8 s) |
| `colour-sweep` | A band crosses the picture in its original colours (with another colour mode) | `sweep-every` |
| `drift` | The photo slides and zooms slowly under the characters while the frame stays put, so the art keeps being made again | `drift-amount` (0.08: up to 8 %), `drift-period` (90 s) |
| `cursor` | A prompt line `❯ █` under the art, the cursor blinking in the picture's colour; now and then it types the picture's name, holds it and erases it | |
| `ripple` | Now and then a slow ring spreads from a point of the picture; the characters it passes step along the ramp and settle back | `ripple-every` (45 s) |
| `decay` | Now and then a few patches of characters crumble into lighter ones, nearly empty out, and build up again | `decay-every` (40 s) |
| `crt` | An old screen: a soft band rolling down, fine scanlines, a slight flicker | `crt-strength` (0.5) |
| `sunlight` | A light crosses the picture with the hours: from the left at `light-from`, highest at midday, gone to the right at `light-to`, off at night. Characters get denser and brighter on the lit side, lighter away from it; the colours stay the picture's | `light-strength` (0.5), `light-from` (7), `light-to` (19) |
| `pulse` | The picture beats with the music playing: denser, brighter characters on loud parts, a slight breathing with the bass | `pulse-strength` (0.6) |
| `lens` | Characters twice as fine around the mouse pointer, over the empty desktop | `lens-size` (160 px) |
| `dust` | A few faint characters (`.` `'` `*`) drift up through the black around the art, twinkling in its colours | |

The music pulse needs the sound level, which a wallpaper cannot read itself: it starts
`wall audio`, a small helper that measures how loud the speakers are (nothing else,
nothing recorded) and answers on `127.0.0.1` only. It stops by itself 15 seconds after
the pulse is turned off. The mouse lens follows the pointer from the desktop window
itself, so the icons' layer lying over the wallpaper does not hide it.

After updating the plugin's own files (not its settings), Plasma loads them again with
`systemctl --user restart plasma-plasmashell` (the desktop and panels blink; windows
stay).

### Sidebar

`wall panel` opens a terminal-like sidebar on the left of the screen, and closes it
again. To open and close it with a key, choose one once:

```sh
wall panel key Meta+Shift+W      # Meta is the Windows key
wall panel key none              # no shortcut any more
```

The shortcut is a normal KDE one: it is listed as **Wall panel** in System Settings,
**Shortcuts**, where it can be changed too. `wall panel key` refuses a combination
another shortcut already uses.

It shows the picture on screen, small and in its colours, with its 3 colours, then the
settings in sections: picture, actions, configurations, transitions, then the effects by
family (motion, characters, light, extras), colours, smoothness, tests and help. One section
is open at a time; the others fold into one line that says what is on in them
(`▸ light   sunlight · old screen`), and the sidebar remembers which one was open. An open section is framed in the
picture's colour (a line down its side, a closing line under it); the settings of a
setting (the amount of shimmer...) hang from it with `├` `└`, and the lines that do
something start with `›`. The
picture section counts down to the next picture (*next in*, `Enter` on it: the next
one now). The
fine settings of an effect (amount, period...) show only while it is on, your own
colours only when cycling through them. The bottom line shows the `liv` command that
does what each change did (so the letters come by themselves), and the keys for the line
under the cursor. The *actions* section does what would otherwise need a terminal:
name the phone pictures (it says how many wait), compare the logo and the wallpaper,
browse, remove this wallpaper (it asks first) and undo; the ones that need a terminal
open in a new Konsole window. The last section, *help*, lists every command of living-ascii by
group (the same list as `liv all`), each with its `liv` letters; `Enter` on one copies it,
ready to paste in a terminal.

| Key | |
|---|---|
| `j` `k` (or ↓ ↑) | move |
| `h` `l` (or ← →) | change the value; on *picture*: previous / next; on a section: close / open |
| `Enter` / `Space` | toggle, open or close a section, or type a colour on *my colour 1-3* |
| `/` | choose a picture by name: type to filter, ↑ ↓, `Enter` |
| `n` `p` | next / previous picture (in test mode: test picture) |
| `r` | a new random mix now (when *random mix* is on) |
| `x` | on a configuration: delete it (`y` to confirm) |
| `i` | name the phone pictures waiting (`logo-inbox name`, in a new window) |
| `c` / `b` | the logo and the wallpaper side by side / browse the wallpapers (new window) |
| `d` / `u` | remove this wallpaper (`y` to confirm) / undo the last removal |
| `g` `G` | top / bottom |
| `?` | every key, with the `liv` letter that does the same in a terminal; `?` again: every command of living-ascii |
| `t` | type in the terminal at the bottom (`Esc`: back to the menu) |
| `v` `V` | the terminal's look: classic, tv, retro |
| `q` `Esc` | close (it slides away, as it came) |

The mouse works too: click a section to open it, a line to select it, click again to
change it. The sidebar slides in once it is drawn (nothing moves after it appears), and
slides back out when closed, by a key or by its shortcut.

At the bottom of the sidebar sits the **terminal**: a real one, in a terminal's
proportions, with your shell in it. Its header shows its keys: `t` (or a click on it)
types in it, and `Esc` gives the keyboard back to the menu (the header and the border
take the picture's colour meanwhile). Under it, a line shows what the menu just ran, as
the short `liv` command, or its answer.

It has three looks, swapped like a carousel (`v`, `V` backwards, a swipe with the
mouse, or a click on the squares under it, next to the look's name); all three take
the same place, the sidebar remembers the one you chose, and the shell keeps running
while the look changes:

- **classic**: plain black, a thin border;
- **tv**: a small flat TV, rounded, with scanlines and a glass reflection;
- **retro**: an old monochrome computer monitor: a beige case, a green phosphor
  screen on slightly curved glass (a shader: scanlines, glow, flicker).

It runs your own shell (`$SHELL`), or the one you choose:

```sh
wall panel shell ~/my-shell/mysh    # any program that reads commands (a shell of your own)
wall panel shell default            # your own shell again
```

It needs the terminal component `qmltermwidget` (Arch: `sudo pacman -S qmltermwidget`);
without it the sidebar works the same, with an empty terminal. A shell other than fish can
run `liv` too: it is also a program (`bin/liv`), which calls the fish function.

The sidebar uses two commands of its own, which can be handy in scripts:
`wall json` (everything it shows, as JSON) and `wall preview NAME [COLUMNS] [ROWS]`
(a picture as coloured characters, as JSON).

### Random mix

`wall random on` (or *random mix* in the sidebar) gives every new picture its own mix.
It picks by family, with 3 or 4 effects every time (`MIX_EFFECTS`), and breathing stays
rare:

| Family | Chances |
|---|---|
| Transition (never the same twice in a row) | morph 31 % · type-in 29 % · fade 28 % · focus 12 % |
| Motion (none after focus, which zooms already) | drift 26 % · breathing 9 % · nothing the rest |
| Characters (often two) | shimmer 44 % · ripple 46 % · decay 44 % |
| Light (one at most) | sweep 27 % · sunlight 24 % · old screen 19 % · colour sweep 13 % |
| Colour mode | original 35 % · palette 20 % · duotone 18 % · mono 15 % · boosted 12 % |
| Extras | cycling 40 % (the picture's own colours 60 % of the time) · dust 51 % · cursor 39 % · main or spread palette, colour version of the transition: even |

**Calmer by the hour** (on at first; `wall random calm on|off`, or *calmer at night* in
the sidebar): the mix follows the time of day.

| | From | The mix |
|---|---|---|
| Day | 7h | as above: 3 or 4 effects, all of them possible |
| Evening | 19h | 2 or 3 effects; no zoom-out transition, no old screen, no breathing, no boosted colours; transitions at 80 % of your speed |
| Night | 22h | 1 or 2 slow effects (dust, drift, shimmer); fade or morph; mono, duotone or palette colours mostly; dimmed; transitions at 65 % of your speed |

The hours are `CALM_HOURS` in `bin/wall`, the moods `MOODS`. Your speed and dimming come
back as they were with `wall random off`. Saved configurations you checked still come
as they are, at any hour.

The music pulse and the mouse lens are not in it: they answer to you. Two mixes in a
row differ in at least 3 settings. The chances are the `MIX_*` lists in `bin/wall`.
`wall random now` (`r` in the sidebar) picks a new mix without changing the picture;
`wall random off` puts your own settings back exactly.

Palette cycling holds each colour, then glides into the next, so a palette with two
close colours and a far one changes smoothly instead of flashing.

### Saved configurations

When a look is worth keeping, save it, then check it to put it on:

```sh
wall preset save "Calm night"   # the living wallpaper's look as it is now
wall preset                     # the list: [x] on the one that is on now
wall preset check calm          # [x]: on now, and kept (part of the name is enough)
wall preset uncheck             # [ ]: your settings from before are back
wall preset random              # check a random one of the saved ones
wall preset random all          # or a random mix of everything there is
wall preset delete calm
```

A configuration is the look: transitions, effects and colours, not the frames per
second. Checking one puts it on with a transition (the wallpaper fades down, changes,
and comes back), and it stays at the next pictures: while one is checked, the random
mix leaves your settings alone. One is checked at a time; checking another switches to
it, and unchecking always goes back to the settings you had before the first. A random
mix of everything shows in the list as `(random mix)` and unchecks the same way.
`wall preset use NAME` puts one on without keeping your settings aside.

In the sidebar it is the **configurations** section: `Enter` (or `Space`, `h`, `l`)
checks or unchecks one, *a random one of these* and *a random mix of everything* do
the same as `random`, `x` deletes one (after `y`), and *save the current one as…* asks
for a name. They are kept in `~/.config/logo-wall-presets.json`.

### Test mode

To try pictures or effects on the real desktop without touching the slideshow, put
them in a folder, `~/Pictures/wall-NAME-test` (the folder used last is used again; at
first, the first such folder that has something in it), and:

```sh
wall test on [FOLDER]     # the timer stops, the desktop shows the first picture
wall test next            # or prev, or: wall test set 3, wall test set 250
wall test off             # exactly what was there before, the timer goes on
```

A test folder can also hold **live samples**: small `.json` files naming a picture and
the living wallpaper settings to show it with, for example
`{"picture": "LookSignalis", "settings": {"Drift": true, "DriftAmount": 0.12}}`. A
sample turns off every effect it does not name, so it shows only its own; test mode
off puts your own settings back. `wall test folder FOLDER` (or *folder* in the
sidebar, when there are several `~/Pictures/wall-*-test` folders) chooses the folder.
For instance a `~/Pictures/wall-effects-test` with one sample per effect lets you see
each one on its own, step by step, then go back.

While it is on, the commands that change the desktop (`next`, `set`, `live`...) wait
until it is off. In the sidebar it is the **tests** section: *test mode* turns it on and
off, *test picture* (or `n` `p`) goes through the pictures.

### Browsing

Two browsers, one per side, with the same keys. Both show the pictures inside the
terminal: `logo-browse` the terminal logos, `wall browse` the desktop wallpapers,
including those kept on the desktop after their logo left the terminal.

| | `logo-browse` | `wall browse` |
|---|---|---|
| Goes through | the terminal logos | the desktop wallpapers |
| Shows | the logo as text | the wallpaper as the whole screen |
| Other views | `c` compare, `o` original photo | `c` compare, `o` original photo |
| Start at a given one | `logo-browse 'OnizukaSmokeB&W'` | `wall browse 'OnizukaSmokeB&W'` |
| Only the newest | `--since 2h`, `--last 5` | `--since 2h`, `--last 5` |
| Only the desktop-only ones | | `--desktop-only` |

`--since` takes `30m`, `2h`, `3d`, `2w`, `today`, `yesterday`, `monday`, `2026-12-01` or
`"2026-12-13 14:00"`; with `--since` or `--last` the newest come first. They combine.
A name opens the browser on that image; `n` / `p` then go on through the others. Part
of the name is enough (`logo-browse oniz`), in any case; if several match, they are
listed. Quote names with `&`, `?` or spaces. It combines with the options:
`wall browse --desktop-only albafica`.

| Key | In both browsers |
|---|---|
| Enter or `n` | next |
| `p` | previous |
| `c` | compare: the terminal logo beside the desktop wallpaper (as the whole screen, real proportions); press again to go back. Stays on while you move. |
| `o` | the original photo it was made from (press again to go back). Stays on while you move; every other key still works. |
| `w` | put its wallpaper on the desktop now (starts the slideshow if it is off) |
| `d` | remove from this side: the terminal in `logo-browse`, the desktop in `wall browse` |
| `b` | remove from both |
| `r` | (`wall browse`) put it back in the terminal |
| `q` | quit |

The same views outside the browsers, for any name:

| Command | Shows |
|---|---|
| `logo-compare NAME` | the terminal logo beside the desktop wallpaper |
| `logo-compare NAME --desktop` | the desktop wallpaper alone |
| `logo-compare NAME --photo` | the original photo |

The pictures are shown directly in Konsole, kitty, WezTerm and Ghostty; elsewhere
through `chafa` if installed, else in a picture viewer.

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
| a terminal logo, while browsing the wallpapers | `r` in `wall browse` |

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
wallpaper_cols = auto            # detail of the wallpapers: by format, or one number for all
wallpaper_cols_wide = 300        # the columns of each format (see Wallpaper formats)
wallpaper_cols_landscape = 250
wallpaper_cols_square = 200
wallpaper_cols_portrait = 150
wallpaper_fill = 0.85            # how much of the screen the art covers
wallpaper_font = CaskaydiaMono Nerd Font Mono
```
After changing a `wallpaper_*` line, run `logo-wallpapers --all` to redraw them.

### Wallpaper formats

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

`logo-wallpapers --formats` lists every wallpaper by format. To try other sizes on
the real desktop, draw test pictures into a folder and use [test mode](#test-mode).

## How it works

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
| Living wallpaper data | `~/.local/share/fastfetch-ascii-art-terminal-theme/live/` |
| Living wallpaper settings | Plasma's (`wall fx`, the sidebar, or the desktop's wallpaper settings) |
| Saved configurations | `~/.config/logo-wall-presets.json` |
| The sidebar's open section | `~/.config/wall-panel.conf` |
| Settings | `~/.config/logo-convert.conf` |
| Removed logos, wallpapers and photos | the Trash |
| Pictures from the phone | Drive `logos-inbox` → `~/Downloads/To_name` (`logo-inbox status`) |

## Tests

```sh
./tests/test.sh
```

They use generated test images and only `zz-t-*` file names, and clean up after
themselves. The `wall` tests never touch your desktop; the sidebar test opens the
sidebar for a few seconds without taking the keyboard, against a stand-in `wall`.

## Uninstall

```sh
./uninstall.sh
```

Your previous wallpaper is put back, and the Living ASCII plugin, the sidebar and its
shortcut are removed. Logos, photos, wallpapers and backups are kept.

## License

MIT, see [LICENSE](LICENSE).
