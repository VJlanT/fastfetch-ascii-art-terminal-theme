# Commands

[← back to the README](../README.md)

Everything goes through one command, `liv`, built like git: `liv COMMAND [ARGS]`.
`liv help` lists them, `liv help COMMAND` (or `liv COMMAND --help`) explains one, and Tab
completes every word with what it does. Everything here can also be done in the
[sidebar](sidebar.md); its bottom bar shows, after each change, the `liv` command that
does the same.

Five shortcuts for every day: `n` `p` `r` `hw` `sw`.

## Every day

| | | |
|---|---|---|
| `liv` | | open / close the sidebar (the same as `Meta+Shift+W`) |
| `liv next` / `liv prev` | `n` / `p` | next / previous picture |
| `liv mix` | `r` | a new random mix of effects now |
| `liv mix on` / `off` | | a new mix at every picture / your own settings back |
| `liv mix mode MODE` | | auto (by the hour), vivid, balanced, focus (quiet, for working), night |
| `liv mix bw on` / `off` | | black and white, with any mode |
| `liv windows hide` / `show` | `hw` / `sw` | minimize every window (only the picture and the sidebar) / show them all again |

## The desktop

| | |
|---|---|
| `liv status` | what is on screen, how it is drawn, when it changes |
| `liv show NAME` | this picture now (part of the name is enough) |
| `liv show` | the picture of the logo in this terminal |
| `liv list` | every picture (`*` = on screen) |
| `liv browse [NAME]` | look through the wallpapers in the terminal (`--since 2h`, `--last 5`, `--desktop-only`) |
| `liv browse --logos [NAME]` | look through the terminal logos instead |
| `liv slideshow on` / `off` | start / stop (off: your old wallpaper back) |
| `liv slideshow pause` / `resume` | stay on this picture / change again |
| `liv slideshow every 10m` | how often (m, h or d; at least 1m) |
| `liv slideshow order random` / `name` | random order (every picture once before any repeats) / alphabetical |
| `liv live on` / `off` | drawn live as coloured ASCII, with effects / still pictures |

## Effects

| | |
|---|---|
| `liv set` | every setting of the living wallpaper, with its value |
| `liv set NAME [VALUE]` | one of them, or change it: `liv set transition focus`, `liv set shimmer on`, `liv set columns 200` |
| `liv config` | the saved configurations (`[x]`: on now) |
| `liv config save NAME` | save the settings as they are now |
| `liv config on NAME` / `off` | put one on (kept at the next pictures) / your settings from before back |
| `liv config keep` | keep the mix on now for every picture |
| `liv config random` | keep a saved one picked by chance (`random all`: a random mix, kept for every picture) |
| `liv config delete NAME` | |
| `liv stop` | a black screen and nothing running in the background (no picture changes, no conversions, nothing from the phone), kept after a restart |
| `liv start` | everything back as it was before `liv stop`: the same picture, settings and slideshow; what came in meanwhile is done then |
| `liv test on [FOLDER]` | test mode: the desktop shows the pictures of FOLDER; `next`, `prev`, `off` |
| `liv extend setup` | install what extending pictures needs, once (about 1.1 GB) |
| `liv extend [NAME...]` | extend the narrow pictures not done yet, or these (about 20 s each); `liv extend list`: which are done |

See [the living wallpaper](living-wallpaper.md) for every setting and effect.

## Removing

| | |
|---|---|
| `liv remove [NAME]` | the logo and its wallpaper (default: the picture on screen) |
| `liv remove [NAME] --desktop` | the wallpaper only (the terminal logo stays) |
| `liv remove [NAME] --terminal` | the terminal logo only (default: the one shown last) |
| `liv undo` | put back what the last removal took |
| `liv restore NAME` | bring a removed picture back from the Trash (`liv restore`: the list) |

## The terminal logo

| | |
|---|---|
| `liv logo next` / `prev` | the next / previous logo, in this terminal and the new ones |
| `liv logo name` | the logo shown in this terminal |
| `liv logo compare [NAME]` | the terminal logo and its wallpaper side by side |
| `liv logo palette NAME` | its 3 main colours (hex) |

## From your phone

| | |
|---|---|
| `liv inbox` | fetch from the phone inbox, let Claude name them, move them to `logos-in` (`--yes`, `--model sonnet`) |
| `liv inbox status` | where it looks, what waits there |
| `liv inbox setup [WHERE]` | where the phone pictures come from: a cloud (asks, signs in once), `remote:folder`, a folder here, or `off` |
| `liv settings` | the settings of this computer: folders, terminal, font (`set KEY VALUE`, `unset KEY`, `get KEY`) |

## The sidebar

| | |
|---|---|
| `liv sidebar go` | back into the open sidebar from another window (`Meta+Ctrl+W`) |
| `liv sidebar key COMBO` | its open / close shortcut, e.g. `Meta+Shift+W` (`none`: no shortcut) |
| `liv sidebar go-key COMBO` | the "go" shortcut, e.g. `Meta+Ctrl+W` |
| `liv sidebar shell PATH` | the shell in its terminal (`default`: yours) |

## Behind liv

`liv` runs internal programs kept off the PATH, in `~/.local/lib/living-ascii`: `wall`
(the slideshow and the living wallpaper), `logo-convert` and `logo-wallpapers` (photos
to logos to wallpapers, started by themselves when a photo arrives), `logo-inbox`,
`art-drop`, `logo-undo`, `logo-restore`, `logo-compare`, `logo-palette`. The timers,
the sidebar and the notifications use them directly; you never need to.
