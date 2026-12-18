# The sidebar

[← back to the README](../README.md)

`liv` opens a terminal-like sidebar on the left of the screen, and closes it
again. To open and close it with a key, choose one once:

```sh
liv sidebar key Meta+Shift+W      # Meta is the Windows key
liv sidebar key none              # no shortcut any more
```

While it is open you can still work in your other windows: it takes the keyboard when it
opens or when you click it, and lets it go when another window is used. Its top bar shows
which: after *wall*, a tiny snake of braille dots goes round (`┌─[ wall ⠏ ]`) while you
are in it, and stops, grey, while you are elsewhere. A second shortcut
brings you straight back into it, without closing or reloading anything (and opens it if it
is closed):

```sh
liv sidebar go-key Meta+Ctrl+W     # liv sidebar go: the same, typed
```

The shortcut is a normal KDE one: it is listed as **Living ASCII sidebar** (and *Living ASCII sidebar: go into it*) in System Settings,
**Shortcuts**, where it can be changed too. `liv sidebar key` refuses a combination
another shortcut already uses.

It shows the picture on screen, small and in its colours, with its 3 colours, then its
sections, by what you are looking for:

| Section | What is in it |
|---|---|
| **wallpaper** | the picture, the slideshow (changing, with the time left before the next picture; every, order, live or still) |
| **appearance** | how it looks overall, by itself: *mix each picture* with *another mix*, its *mode* and *black & white*; the *configurations* that keep a look |
| **transitions**, **motion**, **characters**, **light**, **extras**, **colours** | every effect by hand, by family |
| **actions** | windows, the terminal's logo on the desktop, phone inbox, compare, browse, remove, *no extension* (for the picture on screen), undo |
| **system** | performance: the wallpaper's frames per second; the sidebar: which screen it opens on (laptop, other, both, mouse), in background |
| **tests** | test mode and its folder (on top, open, while the tests run) |
| **help** | every command, to copy |

One section is open at a time; the others fold into one line that says in a few words
what is on in them (`▸ characters   puddle · shimmer`), and the sidebar remembers which
one was open. `h` opens a small *about* box above the terminal saying what the line under
the cursor does (it follows the cursor; `h` again closes it). When something is hard to find,
`/` finds it: type part of a name (`shim`, `night`, `typein`, `inbox`, or a picture's
name), and `Enter` goes to it, its section opened, the cursor on it. An open section is framed in the
picture's colour (a line down its side, a closing line under it); the settings of a
setting (the amount of shimmer...) hang from it with `├` `└`, and the lines that do
something start with `›`. The
wallpaper section counts down to the next picture, on the *changing* line. The
fine settings of an effect (amount, period...) show only while it is on, your own
colours only when cycling through them. The bottom line shows the `liv` command that
does what each change did (so the letters come by themselves), and the keys for the line
under the cursor. The *actions* section does what would otherwise need a terminal:
hide every window to see only the picture (and show them all again), name the phone pictures (it says how many wait), compare the logo and the wallpaper,
browse, remove this wallpaper (it asks first) and undo; the ones that need a terminal
open in a new Konsole window. The last section, *help*, lists every command of living-ascii by
group (the same list as `liv help`), each with its `liv` letters; `Enter` on one copies it,
ready to paste in a terminal.

The keys only move around and open things to look at; whatever acts (next picture, new
mix, remove, windows...) is a line in a section, done with `Enter`, so a stray key press
launches nothing.

| Key | |
|---|---|
| `j` `k` (or ↓ ↑) | move |
| ← → (or `l`) | change the value; on *picture*: previous / next; on a section: close / open |
| `h` | what the line under the cursor does, in a box above the terminal; `h` again: hide it |
| `Enter` / `Space` | toggle, open or close a section, or type a colour on *my colour 1-3* |
| `/` | find a setting, an action, a value or a picture by name: type to filter, ↑ ↓, `Enter` goes to it |
| `x` | on a configuration: delete it (`Enter` or `y` to confirm) |
| `e` | the last error, whole (over the terminal) |
| `g` `G` | top / bottom |
| `?` | every key, with the `liv` letter that does the same in a terminal; `?` again: every command of living-ascii |
| `t` | open the terminal at the bottom and type in it (`Esc`: back to the menu, the terminal folds away) |
| `v` `V` | the terminal's look: classic, tv, retro |
| `q` `Esc` | close (it slides away, as it came) |

The mouse works too: click a section to open it, a line to select it, click again to
change it. The sidebar slides in once it is drawn (nothing moves after it appears), and
slides back out when closed, by a key or by its shortcut. In *system*, under *wallpaper*:
frames per second, *pause if covered* and *fps on battery*; under *sidebar*, *screen*
(which screen it opens on: the laptop's, the other one, both, or the one with the mouse;
changing it moves it there at once. *both* opens a second sidebar on the other screen: the
two work on their own (each its own place in the lists, its own terminal; click one to type
in it), the settings are shared, and closing one closes both) and *run in
background* keeps the sidebar running hidden when closed: the next opening is then immediate (no start, the terminal's shell still
there); unchecked, it quits each time.

At the bottom of the sidebar sits the **terminal**: a real one, with your shell in it.
It stays folded (only its header and bottom bar), so the sections have the room; `t`
opens it, in a terminal's proportions, to type in, and `Esc` gives the keyboard back to
the menu and folds it again (the shell keeps running behind) (the header and the border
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
- **retro**: a green phosphor screen, the terminal on slightly curved glass (a shader:
  scanlines, glow, flicker).

It runs your own shell (`$SHELL`), or the one you choose:

```sh
liv sidebar shell ~/my-shell/mysh    # any program that reads commands (a shell of your own)
liv sidebar shell default            # your own shell again
```

It needs the terminal component `qmltermwidget` (Arch: `sudo pacman -S qmltermwidget`);
without it the sidebar works the same, with an empty terminal. A shell other than fish can
run `liv` too: it is also a program (`bin/liv`), which calls the fish function.

Behind the scenes it asks the internal `wall` program (`wall json`: everything it shows;
`wall preview NAME`: a picture as coloured characters).
