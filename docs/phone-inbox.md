# From your phone

[← back to the README](../README.md)

Away from the computer, send pictures to a folder: in your cloud (Google Drive, Dropbox,
OneDrive, Nextcloud, or any other one [rclone](https://rclone.org) reaches), or straight to
this computer (a folder Syncthing or KDE Connect fills). The computer brings them in when
it is back online.

## Set it up, once

```sh
liv inbox setup
```

It asks where your phone will send the pictures:

| Choice | What happens |
|---|---|
| Google Drive, Dropbox, OneDrive, pCloud, Box | a sign-in page opens in the browser, once: allow rclone. It makes the folder (`logos-inbox`, or the name you give). |
| Nextcloud, ownCloud, or another cloud | rclone asks its own questions (address, user...): answer `n` for a new remote, and give it the name you chose. |
| An rclone remote you already set up | its name and a folder in it. |
| A folder on this computer | no cloud, no rclone: a folder of its own (`~/Phone-inbox`). Syncthing: share a folder of the phone with it. KDE Connect: in its settings here, received files go to that folder. |
| None | no phone inbox (the timer stops). |

The cloud choices need rclone (`sudo pacman -S rclone`, `sudo apt install rclone`,
`sudo dnf install rclone`). To say it at once instead, without the questions:
`liv inbox setup gdrive:logos-inbox` (an rclone remote and a folder in it),
`liv inbox setup ~/Phone-inbox`, or `liv inbox setup off`. Then `liv inbox status` says
where it looks and what is waiting there.

The folder must be one of its own: every picture put in it is taken away. So
`liv inbox setup` refuses your Downloads, Pictures or home folder, and a folder that
holds other things.

## Every day

On the phone (Android), for a picture in the gallery, the browser or a chat:
**Share → your cloud's app (Drive, Dropbox, OneDrive...) → the folder → Upload**. GIFs too.
With a folder on this computer: put the picture in the shared folder (Syncthing), or
**Share → KDE Connect**.

On the computer, `logo-inbox` looks in that folder at login and every 10 minutes
(`logo-inbox.timer`). It *moves* the pictures into `~/Downloads/To_name`, so the inbox
folder empties itself (with a folder on this computer, a picture still arriving waits for
the next look), and a notification says how many came in: **Name them** opens a
terminal running `liv inbox` (below), **Open the folder** shows them. A picture you
already have (the same file as one in `logos-in` or its `done/`) is skipped and goes to
the Trash, so sending one twice does not make two logos. They wait there to be named, then go to `~/Pictures/logos-in` as usual. When
their wallpapers are ready, another notification lists the new ones: **Show them** puts
the first on the desktop and the others next in the slideshow (`wall new`).

To name them, one command does it all:

```sh
liv inbox
```

It fetches what is still in the inbox, then Claude (the `claude` command of Claude Code,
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
way. While the computer is off or offline, nothing is lost: the pictures wait in the cloud.

## Notes

With Google Drive, rclone needs access to your whole Drive to see files the phone
uploaded (Google gives no narrower access for that); it only ever reads and moves the
inbox folder. Other clouds: the same, it only touches that folder.

The folder the pictures wait in to be named, `~/Downloads/To_name`, is a setting too:
`liv settings set inbox_to FOLDER` (see `liv settings`). Before `liv inbox setup` existed
the inbox was always Google Drive's `gdrive:logos-inbox`: with no choice made and an rclone
remote called `gdrive`, that is still where it looks.
