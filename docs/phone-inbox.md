# From your phone

[← back to the README](../README.md)

Away from the computer, send pictures to a Google Drive folder; the computer brings them
in when it is back online.

On the phone (Android), for a picture in the gallery, the browser or a chat:
**Share → Drive → `logos-inbox` → Upload**. GIFs too.

On the computer, `logo-inbox` looks in that folder at login and every 10 minutes
(`logo-inbox.timer`). It *moves* the pictures into `~/Downloads/To_name`, so the Drive
folder empties itself, and a notification says how many came in: **Name them** opens a
terminal running `liv inbox` (below), **Open the folder** shows them. A picture you
already have (the same file as one in `logos-in` or its `done/`) is skipped and goes to
the Trash, so sending one twice does not make two logos. They wait there to be named, then go to `~/Pictures/logos-in` as usual. When
their wallpapers are ready, another notification lists the new ones: **Show them** puts
the first on the desktop and the others next in the slideshow (`wall new`).

To name them, one command does it all:

```sh
liv inbox
```

It fetches what is still in Drive, then Claude (the `claude` command of Claude Code,
which can only read small copies of the pictures) looks at everything in `To_name` and
proposes a name for each, in the style of yours (`TonyMontanaSunsetGun`), never one
already used. You check the list: `Enter` takes them all, `r` goes one by one (keep it,
type another name, `s` skip, `o` open the picture), `n` moves nothing. Then they go to
`~/Pictures/logos-in`, and the usual watchers make their logos and wallpapers.
`--yes` skips the questions; `--model sonnet` uses another model. It counts against
your Claude usage (2 pictures took about $0.07 in a test; pictures go 12 at a time, so
the fixed part of each question is shared); the command prints what it used. That
amount is only how much usage it was: with a Claude plan (signed in with claude.ai) it
is included, nothing to pay; only with an Anthropic API key is it billed.

Pictures that are not JPEG or GIF (a PNG screenshot, WebP, HEIC) become JPEG on the
way. While the computer is off or offline, nothing is lost: the pictures wait in Drive.

Once, to set it up:

```sh
sudo pacman -S rclone
rclone config create gdrive drive scope=drive    # a Google sign-in page opens
rclone mkdir gdrive:logos-inbox                   # the folder, if it is not there yet
systemctl --user enable --now logo-inbox.timer
liv inbox status                                 # where it looks, what is waiting
```

`rclone` needs access to your whole Drive to see files the phone uploaded (Google gives
no narrower access for that); it only ever reads and moves the `logos-inbox` folder.
Another folder or drive: `inbox = remote:folder` in `~/.config/logo-convert.conf`
(`inbox_to = …` for another destination).
