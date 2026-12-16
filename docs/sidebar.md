# The sidebar

[← back to the README](../README.md)

`wall panel` opens a terminal-like sidebar on the left of the screen, and closes it
again. To open and close it with a key, choose one once:

```sh
wall panel key Meta+Shift+W      # Meta is the Windows key
wall panel key none              # no shortcut any more
```

While it is open you can still work in your other windows: it takes the keyboard when it
opens or when you click it, and lets it go when another window is used. A second shortcut
brings you straight back into it, without closing or reloading anything (and opens it if it
is closed):

```sh
wall panel go-key Meta+Ctrl+W     # wall panel go: the same, typed
```

The shortcut is a normal KDE one: it is listed as **Wall panel** in System Settings,
**Shortcuts**, where it can be changed too. `wall panel key` refuses a combination
another shortcut already uses.

It shows the picture on screen, small and in its colours, with its 3 colours, then the
settings in sections: picture, actions, configurations, transitions, then the effects by
family (motion, characters, light, extras), colours, performance, tests and help. One section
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
hide every window to see only the picture (and show them all again), name the phone pictures (it says how many wait), compare the logo and the wallpaper,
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
| `e` | the last error, whole (over the terminal) |
| `m` / `M` | hide every window (minimized), only the picture and the sidebar / show them all again |
| `g` `G` | top / bottom |
| `?` | every key, with the `liv` letter that does the same in a terminal; `?` again: every command of living-ascii |
| `t` | type in the terminal at the bottom (`Esc`: back to the menu) |
| `v` `V` | the terminal's look: classic, tv, retro |
| `q` `Esc` | close (it slides away, as it came) |

The mouse works too: click a section to open it, a line to select it, click again to
change it. The sidebar slides in once it is drawn (nothing moves after it appears), and
slides back out when closed, by a key or by its shortcut. In *performance*, under *wallpaper*:
frames per second, *pause if covered* and *fps on battery*; under *sidebar*, *run in
background* keeps the sidebar running hidden when closed: the next opening is then immediate (no start, the terminal's shell still
there); unchecked, it quits each time.

At the bottom of the sidebar sits the **terminal**: a real one, in a terminal's
proportions, with your shell in it. Its header shows its keys: `t` (or a click on it)
types in it, and `Esc` gives the keyboard back to the menu (the header and the border
take the picture's colour meanwhile; its cursor only shows then). Copy and paste as in
Konsole: select with the mouse (a double click: a word), `Ctrl+Shift+C` copies,
`Ctrl+Shift+V` or `Shift+Insert` or a right click pastes, the middle button pastes the
selection. Under it, the sidebar's bottom bar closes its frame, like its top bar:
`└─[ $ liv n ]────[ ■ □ □ classic ]─┘`, with what the menu just ran (as the short `liv`
command) or its answer, and which look the terminal has. When something goes wrong, the
error shows there in the picture's colour, and `e` opens it whole over the terminal
(`j` `k` to scroll, `e` or `Esc` to go back).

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
