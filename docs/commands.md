# Commands

Everything here can also be done in the [sidebar](sidebar.md), with a few keys. In a terminal, `liv ?` lists the short letters, `liv all` every command, `wall help` everything `wall` does.

[← back to the README](../README.md)

## `liv`: everything in a letter or two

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
| `liv lv on` / `off` | living wallpaper / still pictures |
| `liv hw` / `liv sw` | hide every window (minimized, not closed): only the picture and the sidebar / show them all again | `liv dd [NAME]` | remove both |
| **Effects** | | `liv u` | undo the last removal |
| `liv r` | a new random mix now (`r on`, `r off`, `r calm on`) | `liv rs [NAME]` | bring one back from the Trash |
| `liv f [NAME [VALUE]]` | living wallpaper settings | **Phone** | |
| `liv pr` | saved configurations: `pr s NAME` save, `pr c NAME` check (on now), `pr x` uncheck (back), `pr r` random (`pr r all`: anything), `pr d NAME` delete | `liv i` / `liv is` | name what came from the phone / what waits in Drive |
| `liv t` | test mode (`t on FOLDER`, `t n`, `t p`, `t off`) | | |

`liv -b` works like `liv b`. A word `liv` does not know goes to `wall` as it is
(`liv preset save Calm` = `wall preset save Calm`).

## Terminal: `logo-*`

| What | How |
|---|---|
| Name of the logo in this terminal | `logo-name` |
| Next / previous logo | `logo-next`, `logo-prev` |
| Look through the logos | `logo-browse [NAME] [--since 2h] [--last 5]` (see [Browsing](terminal-logos.md#browsing)) |
| Compare one logo's versions, or see its photo | `logo-compare NAME`, `logo-compare NAME --desktop`, `logo-compare NAME --photo` |

## Desktop: `wall`

The [sidebar](sidebar.md) does all of this with a few keys; the commands are the same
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
| Look through the wallpapers | `wall browse [NAME] [--desktop-only] [--since 2h] [--last 5]` (see [Browsing](terminal-logos.md#browsing)) |
| Living wallpaper on / off ([more](living-wallpaper.md)) | `wall live on` / `wall live off` |
| Its settings, from the terminal | `wall fx` (all, with their values) / `wall fx speed` (one) / `wall fx transition focus` (change one) |
| A new mix of effects at every picture ([more](living-wallpaper.md#random-mix)) | `wall random on` / `wall random now` / `wall random off` |
| Saved configurations ([more](living-wallpaper.md#saved-configurations)) | `wall preset` / `wall preset save NAME` / `wall preset use NAME` / `wall preset check NAME` |
| Test pictures on the desktop, then back ([more](living-wallpaper.md#test-mode)) | `wall test on [FOLDER]` / `wall test next` / `wall test off` |
| The sidebar ([more](sidebar.md)) | `wall panel` (open / close) / `wall panel key Meta+Shift+W` (its shortcut) |
| Every command of living-ascii, in one list | `wall commands` (or `liv all`) |
| Only the picture: every window minimized (not closed) / all back | `wall windows hide` / `wall windows show` (or `liv hw` / `liv sw`) |
| The sidebar's actions, typed | `wall inbox` (name the phone pictures) / `wall compare [NAME]` / `wall undo` |
| All the commands | `wall help` |

The pictures are in `~/Pictures/logo-wallpapers`, so they also work with Plasma's own
slideshow (right-click the desktop, **Desktop and Wallpaper**, **Slideshow**, add the
folder) if you prefer it to `wall`; don't use both at once.
