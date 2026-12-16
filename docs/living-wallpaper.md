# The living wallpaper

The pictures redrawn live as coloured ASCII on the desktop: effects, the random mix, saved configurations and test mode.

[← back to the README](../README.md)

## Drawn live

`liv live on` (*drawn: live* in the sidebar) swaps the still pictures for **Living ASCII**, a Plasma wallpaper that
draws the same pictures live, character by character, from their photos: the same
characters, colours and place on the screen as the PNG, but they can move. Every
`liv` command keeps working; changing picture plays a transition. `liv live off` goes
back to the still pictures.

Transitions: *morph* (characters climb down and up the ramp), *focus* (zooms out and
back in), *typein* (a cursor types the new picture over the old one, line by line, so
the shape never jumps), *fade*, *cut*. A new mix or configuration fades the wallpaper
down and back up instead of switching at once.

| Family | Settings (`liv set NAME VALUE`) |
|---|---|
| Transitions | `transition` morph, focus, typein, fade, cut · `transition-colour` on/off · `speed` 0.3-3 |
| Reactions | `columns` (0 = as the PNG, by format; same space, bigger or smaller characters) · the effects below, each `on`/`off` with its own settings · `night-dim` on/off |
| Colours | `colour-mode` original, palette, mono, duo, white, boosted · `palette` main (the most used colours) or spread (the 3 farthest apart) · `colour-by-hour` on/off · `cycle` on/off, `cycle-source` picture, synthwave, sunset, ocean, forest, fire, ice, neon, gold, tour (every palette in turn, gliding from one to the next), custom, `cycle-period`, `custom1`-`custom3` #rrggbb · `colour-sweep` on/off |
| Performance | `fps` 5-60 (only while something moves; a still picture costs nothing) · `pause-covered` on/off (stops while a maximized or fullscreen window hides the desktop; on at first) · `battery-fps` 0-60 (at most this many on battery, 10 at first; 0: as on mains) |

```sh
liv set                          # every setting, its value and what it accepts
liv set cycle-source             # the value of one
liv set cycle-source sunset      # change it (Tab completes names and values)
liv set transition fo            # the first letters are enough: focus
liv set speed 9                  # out of range: kept at the limit (3)
```

Colours stay smooth: in a transition each picture keeps its own colours (the one
leaving in its colours, the one coming in its colours from its first character), and
changing a colour setting (mode, cycled palette, your colours, or the hour with
`colour-by-hour`) glides from the old colours to the new ones in under a second.

Only `boosted` and the cycle palettes other than `picture` use colours that are not in
the picture. The same settings are in the desktop's wallpaper settings (right-click the
desktop, **Desktop and Wallpaper**) and in the sidebar.

### Effects

All off at first; turn them on with `liv set NAME on`, in the sidebar (under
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

## Random mix

`liv mix on` (or *mix each picture* in the sidebar) gives every new picture its own mix.
While a configuration is checked (below) it waits: the sidebar says *paused*.
Don't like the mix on screen? `liv r` (or *another mix* under it in the sidebar) draws
a new one at once; the next picture still gets its own.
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

**Calmer by the hour** (on at first; `liv mix calm on|off`, or *calmer at night* in
the sidebar): the mix follows the time of day.

| | From | The mix |
|---|---|---|
| Day | 7h | as above: 3 or 4 effects, all of them possible |
| Evening | 19h | 2 or 3 effects; no zoom-out transition, no old screen, no breathing, no boosted colours; transitions at 80 % of your speed |
| Night | 22h | 1 or 2 slow effects (dust, drift, shimmer); fade or morph; mono, duotone or palette colours mostly; dimmed; transitions at 65 % of your speed |

The hours are `CALM_HOURS` in `bin/wall`, the moods `MOODS`. Your speed and dimming come
back as they were with `liv mix off`. Saved configurations you checked still come
as they are, at any hour.

The music pulse and the mouse lens are not in it: they answer to you. Two mixes in a
row differ in at least 3 settings. The chances are the `MIX_*` lists in `bin/wall`.
`liv mix` (`r` in the sidebar) picks a new mix without changing the picture;
`liv mix off` puts your own settings back exactly.

Palette cycling holds each colour, then glides into the next, so a palette with two
close colours and a far one changes smoothly instead of flashing.

## Saved configurations

When a look is worth keeping, save it, then check it to put it on:

```sh
liv config save "Calm night"   # the living wallpaper's look as it is now
liv config                     # the list: [x] on the one that is on now
liv config on calm          # [x]: on now, and kept (part of the name is enough)
liv config off             # [ ]: your settings from before are back
liv config random              # keep a saved one, picked by chance
liv config keep                # keep the mix on now for every picture
liv config random all          # or a random mix, kept for every picture
liv config delete calm
```

A configuration is the look: transitions, effects and colours, not the frames per
second. Checking one puts it on with a transition (the wallpaper fades down, changes,
and comes back), and it stays at the next pictures: while one is checked, the mix at
each picture is paused. One is checked at a time; checking another switches to
it, and unchecking always goes back to the settings you had before the first. A mix kept this
way has no saved name: it shows as `(kept mix)` (`liv config keep`, the mix on now)
or `(random mix)` (`liv config random all`), and unchecks the same way: then every
picture gets its own mix again. The sidebar's bottom line names the configuration
each command put on or took off.
`liv config use NAME` puts one on without keeping your settings aside.

In the sidebar it is the **configurations** section: `Enter` (or `Space`, `h`, `l`)
checks or unchecks one, *keep one of these* and *keep this mix* do
the same as `random` and `keep`, `x` deletes one (after `y`), and *save the current one as…* asks
for a name. They are kept in `~/.config/logo-wall-presets.json`.

## Test mode

To try pictures or effects on the real desktop without touching the slideshow, put
them in a folder, `~/Pictures/wall-NAME-test` (the folder used last is used again; at
first, the first such folder that has something in it), and:

```sh
liv test on [FOLDER]     # the timer stops, the desktop shows the first picture
liv test next            # or prev, or: liv test set 3, liv test set 250
liv test off             # exactly what was there before, the timer goes on
```

A test folder can also hold **live samples**: small `.json` files naming a picture and
the living wallpaper settings to show it with, for example
`{"picture": "LookSignalis", "settings": {"Drift": true, "DriftAmount": 0.12}}`. A
sample turns off every effect it does not name, so it shows only its own; test mode
off puts your own settings back. `liv test folder FOLDER` (or *folder* in the
sidebar, when there are several `~/Pictures/wall-*-test` folders) chooses the folder.
For instance a `~/Pictures/wall-effects-test` with one sample per effect lets you see
each one on its own, step by step, then go back.

While it is on, the commands that change the desktop (`next`, `set`, `live`...) wait
until it is off. In the sidebar it is the **tests** section: *test mode* turns it on and
off, *test picture* (or `n` `p`) goes through the pictures.
